"""Tests for burst-quality scoring, fallback alignment, and fusion quality."""

from __future__ import annotations

import unittest

import cv2
import numpy as np

from pipeline.fusion import align_to_reference, fuse_frames, sharpness_score


class FusionTest(unittest.TestCase):
    """Uses a known clean image so quality improvements have a fixed reference."""

    def test_sharpness_identifies_blur_and_fusion_beats_worst_input(self) -> None:
        base = np.full((120, 260), 225, dtype=np.uint8)
        cv2.putText(base, "EXP 31/08/2027", (8, 65), cv2.FONT_HERSHEY_SIMPLEX, 0.72, 25, 2)
        random = np.random.default_rng(12)
        noisy = np.clip(base.astype(np.int16) + random.normal(0, 18, base.shape), 0, 255).astype(np.uint8)
        worst = cv2.GaussianBlur(base, (25, 25), 0)
        fused = fuse_frames([base, noisy, worst])
        worst_error = float(np.mean((worst.astype(float) - base.astype(float)) ** 2))
        fused_error = float(np.mean((fused.image.astype(float) - base.astype(float)) ** 2))
        self.assertGreater(sharpness_score(base), sharpness_score(worst))
        self.assertLess(fused_error, worst_error)
        self.assertGreaterEqual(fused.frames_used, 1)

    def test_alignment_returns_safe_noop_for_shape_mismatch(self) -> None:
        reference = np.zeros((50, 60), dtype=np.uint8)
        candidate = np.zeros((40, 60), dtype=np.uint8)
        aligned, succeeded = align_to_reference(reference, candidate)
        self.assertFalse(succeeded)
        self.assertEqual(aligned.shape, candidate.shape)


if __name__ == "__main__":
    unittest.main()
