"""Contract tests for the real service using fake OCR only at the model boundary."""

from __future__ import annotations

import base64
import unittest

import cv2
import numpy as np
from fastapi.testclient import TestClient

from app.main import app
from pipeline.ocr import FakeOcrEngine
from pipeline.recognition import RecognitionPipeline
from pipeline.regions import HeuristicRegionDetector


class ServiceApiTest(unittest.TestCase):
    """Proves additive metadata does not displace Flutter's required response keys."""

    def setUp(self) -> None:
        engine = FakeOcrEngine()
        app.state.pipeline = RecognitionPipeline(engine, HeuristicRegionDetector(engine))
        self.client = TestClient(app)

    def test_recognition_uses_real_pipeline_shape_with_additive_metadata(self) -> None:
        image = np.full((80, 180, 3), 180, dtype=np.uint8)
        ok, encoded = cv2.imencode(".jpg", image)
        self.assertTrue(ok)
        jpeg = base64.b64encode(encoded.tobytes()).decode("ascii")
        response = self.client.post(
            "/v1/recognition/expiry",
            json={
                "barcode": "8901234567890",
                "frames": [{"id": f"frame-{index}", "jpeg_base64": jpeg} for index in range(5)],
            },
        )
        self.assertEqual(response.status_code, 200)
        payload = response.json()
        self.assertEqual(payload["raw_text"], "EXP 31/08/2027")
        self.assertIn("confidence", payload)
        self.assertIn("barcode", payload)
        self.assertIn("processing_metadata", payload)
        self.assertEqual(payload["processing_metadata"]["detector"], "HeuristicRegionDetector")


if __name__ == "__main__":
    unittest.main()
