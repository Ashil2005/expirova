"""Constructors that select real or deterministic OCR without global model state."""

from __future__ import annotations

import os

from pipeline.ocr import FakeOcrEngine, PaddleOcrEngine
from pipeline.recognition import RecognitionPipeline
from pipeline.regions import HeuristicRegionDetector


def create_recognition_pipeline() -> RecognitionPipeline:
    """Builds the default real pipeline, reserving the fake only for explicit CI selection."""

    engine_name = os.environ.get("EXPIRO_OCR_ENGINE", "paddle").strip().lower()
    engine = FakeOcrEngine() if engine_name == "fake" else PaddleOcrEngine()
    return RecognitionPipeline(engine, HeuristicRegionDetector(engine))
