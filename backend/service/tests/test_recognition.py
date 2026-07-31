"""End-to-end pipeline tests using only the deterministic OCR test double."""

from __future__ import annotations

import base64
import unittest

import cv2
import numpy as np

from pipeline.ocr import FakeOcrEngine
from pipeline.recognition import RecognitionPipeline
from pipeline.regions import HeuristicRegionDetector


class RecognitionPipelineTest(unittest.TestCase):
    """Proves the real image stages connect without model weights or a web server."""

    def test_enhanced_fused_pipeline_returns_contract_evidence_and_metadata(self) -> None:
        image = np.full((100, 220, 3), 200, dtype=np.uint8)
        cv2.putText(image, "EXP 31/08/2027", (8, 55), cv2.FONT_HERSHEY_SIMPLEX, 0.55, (25, 25, 25), 2)
        ok, encoded = cv2.imencode(".jpg", image)
        self.assertTrue(ok)
        payload = base64.b64encode(encoded.tobytes()).decode("ascii")
        engine = FakeOcrEngine()
        pipeline = RecognitionPipeline(engine, HeuristicRegionDetector(engine))
        outcome = pipeline.recognize([payload] * 5)
        self.assertEqual(outcome.raw_text, "EXP 31/08/2027")
        self.assertGreater(outcome.confidence, 0.8)
        self.assertEqual(outcome.processing_metadata["frames_used"], 5)
        self.assertEqual(outcome.processing_metadata["detector"], "HeuristicRegionDetector")
        self.assertEqual(len(outcome.regions), 1)

    def test_invalid_frames_return_nonempty_safe_no_read_evidence(self) -> None:
        engine = FakeOcrEngine()
        pipeline = RecognitionPipeline(engine, HeuristicRegionDetector(engine))
        outcome = pipeline.recognize(["not-base64"])
        self.assertEqual(outcome.raw_text, "NO_READ")
        self.assertEqual(outcome.confidence, 0.0)
        self.assertEqual(outcome.processing_metadata["frames_decoded"], 0)


if __name__ == "__main__":
    unittest.main()
