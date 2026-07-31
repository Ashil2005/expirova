"""Tests for heuristic date-panel discovery and the explicit YOLO boundary."""

from __future__ import annotations

import unittest

import numpy as np

from pipeline.ocr import BoundingBox, FakeOcrEngine, OcrToken
from pipeline.regions import HeuristicRegionDetector, YoloRegionDetector


class RegionTest(unittest.TestCase):
    """Ensures date context becomes an expiry ROI without trained detector assets."""

    def test_heuristic_detector_ranks_expiry_context(self) -> None:
        engine = FakeOcrEngine(
            (
                OcrToken("MFG", 0.93, BoundingBox(8, 10, 30, 14)),
                OcrToken("12/2025", 0.88, BoundingBox(44, 10, 70, 14)),
                OcrToken("EXP", 0.96, BoundingBox(8, 42, 30, 14)),
                OcrToken("31/08/2027", 0.97, BoundingBox(44, 42, 96, 14)),
            )
        )
        result = HeuristicRegionDetector(engine).detect(np.zeros((100, 180), dtype=np.uint8))
        self.assertGreaterEqual(len(result.candidates), 2)
        self.assertEqual(result.candidates[0].label, "expiry_date_region")
        self.assertGreater(result.candidates[0].confidence, 0.7)

    def test_yolo_detector_states_its_exact_future_contract(self) -> None:
        with self.assertRaisesRegex(NotImplementedError, "date_region_yolov8.onnx"):
            YoloRegionDetector().detect(np.zeros((20, 20), dtype=np.uint8))


if __name__ == "__main__":
    unittest.main()
