"""Tests for deterministic OCR and parsing PaddleOCR 3.x result keys."""

from __future__ import annotations

import unittest

import numpy as np

from pipeline.ocr import BoundingBox, FakeOcrEngine, OcrToken, _parse_paddle_result


class OcrTest(unittest.TestCase):
    """Avoids model downloads while verifying the real adapter's data conversion."""

    def test_fake_engine_returns_deterministic_tokens(self) -> None:
        image = np.zeros((40, 90), dtype=np.uint8)
        run = FakeOcrEngine().recognize(image)
        self.assertEqual(run.engine, "fake")
        self.assertEqual([token.text for token in run.tokens], ["EXP", "31/08/2027"])

    def test_paddle_result_parser_uses_recognition_keys(self) -> None:
        payload = {
            "rec_texts": ["EXP", "31/08/2027"],
            "rec_scores": [0.97, 0.91],
            "rec_polys": [
                [[2, 4], [30, 4], [30, 18], [2, 18]],
                [[34, 4], [100, 4], [100, 18], [34, 18]],
            ],
        }
        tokens = _parse_paddle_result(payload)
        self.assertEqual(tokens[0], OcrToken("EXP", 0.97, BoundingBox(2, 4, 28, 14)))
        self.assertEqual(tokens[1].box.width, 66)


if __name__ == "__main__":
    unittest.main()
