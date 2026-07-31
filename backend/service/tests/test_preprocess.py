"""Synthetic tests for each independently composable preprocessing stage."""

from __future__ import annotations

import base64
import io
import unittest

import cv2
import numpy as np
from PIL import Image

from pipeline.preprocess import (
    adaptive_threshold,
    bilateral_denoise,
    correct_perspective_or_skew,
    decode_base64_jpeg,
    enhance_local_contrast,
    normalize_exif_orientation,
    preprocess_image,
    specular_mask,
    suppress_specular_glare,
    to_grayscale,
    unsharp_mask,
)


class PreprocessTest(unittest.TestCase):
    """Exercises visible properties instead of assuming CV output is correct."""

    def test_decode_base64_jpeg_returns_bgr_pixels(self) -> None:
        image = np.full((24, 40, 3), (10, 80, 180), dtype=np.uint8)
        ok, encoded = cv2.imencode(".jpg", image)
        self.assertTrue(ok)
        decoded = decode_base64_jpeg(base64.b64encode(encoded.tobytes()).decode("ascii"))
        self.assertEqual(decoded.shape, image.shape)
        self.assertGreater(int(decoded[:, :, 2].mean()), int(decoded[:, :, 0].mean()))

    def test_exif_orientation_rotates_portrait_camera_bytes(self) -> None:
        image = Image.new("RGB", (40, 20), color=(200, 30, 10))
        exif = Image.Exif()
        exif[274] = 6
        buffer = io.BytesIO()
        image.save(buffer, format="JPEG", exif=exif)
        data = buffer.getvalue()
        fallback = cv2.imdecode(np.frombuffer(data, dtype=np.uint8), cv2.IMREAD_COLOR)
        normalized = normalize_exif_orientation(data, fallback)
        self.assertEqual(normalized.shape[:2], (40, 20))

    def test_grayscale_and_bilateral_denoise_reduce_flat_region_variance(self) -> None:
        random = np.random.default_rng(7)
        noisy = np.clip(random.normal(128, 28, size=(90, 120)), 0, 255).astype(np.uint8)
        color = cv2.cvtColor(noisy, cv2.COLOR_GRAY2BGR)
        gray = to_grayscale(color)
        denoised = bilateral_denoise(gray)
        self.assertEqual(gray.shape, noisy.shape)
        self.assertLess(float(denoised.var()), float(gray.var()))

    def test_clahe_increases_low_contrast_dynamic_range(self) -> None:
        gray = np.tile(np.linspace(105, 120, 160, dtype=np.uint8), (100, 1))
        enhanced = enhance_local_contrast(gray)
        self.assertGreater(int(enhanced.max()) - int(enhanced.min()), int(gray.max()) - int(gray.min()))

    def test_glare_suppression_reduces_detected_specular_pixels(self) -> None:
        image = np.full((120, 160, 3), 35, dtype=np.uint8)
        cv2.circle(image, (80, 60), 18, (255, 255, 255), -1)
        before = int(np.count_nonzero(specular_mask(image)))
        after = int(np.count_nonzero(specular_mask(suppress_specular_glare(image))))
        self.assertGreater(before, 500)
        self.assertLess(after, before)

    def test_broad_pale_packaging_is_not_classified_as_glare(self) -> None:
        image = np.full((100, 160, 3), 245, dtype=np.uint8)
        self.assertLess(int(np.count_nonzero(specular_mask(image))), 100)
    def test_perspective_correction_extracts_document_quad(self) -> None:
        image = np.zeros((180, 240, 3), dtype=np.uint8)
        polygon = np.array([[30, 35], [205, 18], [220, 145], [22, 160]], dtype=np.int32)
        cv2.fillConvexPoly(image, polygon, (220, 220, 220))
        corrected = correct_perspective_or_skew(image)
        self.assertNotEqual(corrected.shape[:2], image.shape[:2])
        self.assertGreater(float(corrected.mean()), 100.0)

    def test_unsharp_mask_increases_edge_energy(self) -> None:
        image = np.zeros((100, 180), dtype=np.uint8)
        cv2.putText(image, "EXP", (20, 65), cv2.FONT_HERSHEY_SIMPLEX, 1.4, 255, 4)
        blurred = cv2.GaussianBlur(image, (9, 9), 0)
        sharpened = unsharp_mask(blurred)
        before = cv2.Laplacian(blurred, cv2.CV_64F).var()
        after = cv2.Laplacian(sharpened, cv2.CV_64F).var()
        self.assertGreater(after, before)

    def test_adaptive_threshold_returns_binary_variant(self) -> None:
        gray = np.tile(np.linspace(20, 220, 160, dtype=np.uint8), (100, 1))
        binary = adaptive_threshold(gray)
        self.assertTrue(set(np.unique(binary)).issubset({0, 255}))

    def test_composed_preprocess_keeps_two_matching_variants(self) -> None:
        image = np.full((80, 140, 3), 170, dtype=np.uint8)
        cv2.putText(image, "31/08/2027", (8, 45), cv2.FONT_HERSHEY_SIMPLEX, 0.45, (20, 20, 20), 1)
        result = preprocess_image(image)
        self.assertEqual(result.enhanced.shape, result.thresholded.shape)
        self.assertGreaterEqual(result.glare_fraction, 0.0)


if __name__ == "__main__":
    unittest.main()
