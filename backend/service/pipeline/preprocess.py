"""Classical image preprocessing steps for difficult expiry-date panels."""

from __future__ import annotations

import base64
import binascii
import io
from dataclasses import dataclass

import cv2
import numpy as np
from PIL import Image, ImageOps

BgrImage = np.ndarray
GrayImage = np.ndarray


@dataclass(frozen=True)
class PreprocessVariants:
    """Keeps greyscale and binary evidence because OCR benefits from both."""

    enhanced: GrayImage
    thresholded: GrayImage
    glare_fraction: float


def decode_base64_jpeg(encoded_jpeg: str) -> BgrImage:
    """Decodes request data early so invalid images never reach later CV stages."""

    try:
        jpeg_bytes = base64.b64decode(encoded_jpeg, validate=True)
    except (ValueError, binascii.Error) as error:
        raise ValueError("Frame is not valid base64 JPEG data.") from error
    image = cv2.imdecode(np.frombuffer(jpeg_bytes, dtype=np.uint8), cv2.IMREAD_COLOR)
    if image is None:
        raise ValueError("Frame could not be decoded as a JPEG image.")
    return image


def decode_base64_bytes(encoded_jpeg: str) -> bytes:
    """Preserves original JPEG bytes so EXIF orientation can be recovered separately."""

    try:
        return base64.b64decode(encoded_jpeg, validate=True)
    except (ValueError, binascii.Error) as error:
        raise ValueError("Frame is not valid base64 JPEG data.") from error


def normalize_exif_orientation(jpeg_bytes: bytes, fallback_bgr: BgrImage) -> BgrImage:
    """Applies camera orientation before geometry work so ROIs match the displayed package."""

    try:
        with Image.open(io.BytesIO(jpeg_bytes)) as source:
            normalized = ImageOps.exif_transpose(source).convert("RGB")
            rgb = np.asarray(normalized)
        return cv2.cvtColor(rgb, cv2.COLOR_RGB2BGR)
    except (OSError, ValueError):
        return fallback_bgr.copy()


def to_grayscale(image: BgrImage) -> GrayImage:
    """Removes colour variation that does not help dot-matrix character recovery."""

    return cv2.cvtColor(image, cv2.COLOR_BGR2GRAY)


def bilateral_denoise(gray: GrayImage) -> GrayImage:
    """Suppresses sensor noise while retaining character edges needed by OCR."""

    return cv2.bilateralFilter(gray, d=7, sigmaColor=45, sigmaSpace=45)


def enhance_local_contrast(gray: GrayImage) -> GrayImage:
    """Uses CLAHE to recover faded ink without globally blowing out bright packaging."""

    clahe = cv2.createCLAHE(clipLimit=2.0, tileGridSize=(8, 8))
    return clahe.apply(gray)


def specular_mask(image: BgrImage) -> GrayImage:
    """Finds compact near-white highlights while leaving broad pale packaging untouched."""

    hsv = cv2.cvtColor(image, cv2.COLOR_BGR2HSV)
    mask = cv2.inRange(hsv, (0, 0, 220), (180, 75, 255))
    kernel = np.ones((3, 3), dtype=np.uint8)
    closed = cv2.morphologyEx(mask, cv2.MORPH_CLOSE, kernel, iterations=1)
    component_count, labels, statistics, _ = cv2.connectedComponentsWithStats(closed)
    filtered = np.zeros_like(closed)
    maximum_area = max(1, int(image.shape[0] * image.shape[1] * 0.12))
    for component in range(1, component_count):
        area = int(statistics[component, cv2.CC_STAT_AREA])
        if 9 <= area <= maximum_area:
            filtered[labels == component] = 255
    return filtered


def suppress_specular_glare(image: BgrImage) -> BgrImage:
    """Inpaints compact glare regions so OCR sees local context instead of saturation."""

    return cv2.inpaint(image, specular_mask(image), 3, cv2.INPAINT_TELEA)


def correct_perspective_or_skew(image: BgrImage) -> BgrImage:
    """Attempts document-edge rectification and otherwise keeps a safe no-op image."""

    gray = to_grayscale(image)
    edges = cv2.Canny(gray, 60, 180)
    contours, _ = cv2.findContours(edges, cv2.RETR_LIST, cv2.CHAIN_APPROX_SIMPLE)
    image_area = image.shape[0] * image.shape[1]
    for contour in sorted(contours, key=cv2.contourArea, reverse=True):
        if cv2.contourArea(contour) < image_area * 0.08:
            break
        polygon = cv2.approxPolyDP(contour, 0.02 * cv2.arcLength(contour, True), True)
        if len(polygon) == 4:
            return _four_point_transform(image, polygon.reshape(4, 2).astype(np.float32))
    return image.copy()


def unsharp_mask(gray: GrayImage) -> GrayImage:
    """Restores small character strokes after denoising without inventing new text."""

    blurred = cv2.GaussianBlur(gray, (0, 0), sigmaX=1.0)
    return cv2.addWeighted(gray, 1.6, blurred, -0.6, 0)


def adaptive_threshold(gray: GrayImage) -> GrayImage:
    """Creates a second OCR input for unevenly illuminated panels and curved packs."""

    return cv2.adaptiveThreshold(
        gray,
        255,
        cv2.ADAPTIVE_THRESH_GAUSSIAN_C,
        cv2.THRESH_BINARY,
        31,
        7,
    )


def preprocess_image(image: BgrImage) -> PreprocessVariants:
    """Composes independently testable steps while retaining two OCR-friendly variants."""

    glare_fraction = float(np.count_nonzero(specular_mask(image))) / float(image.size // 3)
    rectified = correct_perspective_or_skew(suppress_specular_glare(image))
    enhanced = unsharp_mask(enhance_local_contrast(bilateral_denoise(to_grayscale(rectified))))
    return PreprocessVariants(
        enhanced=enhanced,
        thresholded=adaptive_threshold(enhanced),
        glare_fraction=glare_fraction,
    )


def _four_point_transform(image: BgrImage, points: np.ndarray) -> BgrImage:
    ordered = _order_points(points)
    top_left, top_right, bottom_right, bottom_left = ordered
    width = int(max(np.linalg.norm(bottom_right - bottom_left), np.linalg.norm(top_right - top_left)))
    height = int(max(np.linalg.norm(top_right - bottom_right), np.linalg.norm(top_left - bottom_left)))
    if width < 2 or height < 2:
        return image.copy()
    destination = np.array(
        [[0, 0], [width - 1, 0], [width - 1, height - 1], [0, height - 1]],
        dtype=np.float32,
    )
    transform = cv2.getPerspectiveTransform(ordered, destination)
    return cv2.warpPerspective(image, transform, (width, height))


def _order_points(points: np.ndarray) -> np.ndarray:
    ordered = np.zeros((4, 2), dtype=np.float32)
    sums = points.sum(axis=1)
    differences = np.diff(points, axis=1).reshape(-1)
    ordered[0] = points[np.argmin(sums)]
    ordered[2] = points[np.argmax(sums)]
    ordered[1] = points[np.argmin(differences)]
    ordered[3] = points[np.argmax(differences)]
    return ordered
