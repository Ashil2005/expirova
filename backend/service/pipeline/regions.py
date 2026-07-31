"""Date-panel localization behind a detector boundary that can later host YOLO."""

from __future__ import annotations

import re
from dataclasses import dataclass
from typing import Protocol

import numpy as np

from .ocr import BoundingBox, OcrEngine, OcrRun, OcrToken

Image = np.ndarray

_DATE_PATTERN = re.compile(
    r"(?:\d{1,2}[./-]\d{1,2}[./-]\d{2,4}|\d{4}[./-]\d{1,2}[./-]\d{1,2}|"
    r"(?:JAN|FEB|MAR|APR|MAY|JUN|JUL|AUG|SEP|OCT|NOV|DEC)[A-Z .-]*\d{2,4}|\d{2}[./-]\d{2,4})",
    re.IGNORECASE,
)
_KEYWORD_PATTERN = re.compile(r"\b(EXP|EXPIRY|BEST\s*BEFORE|MFG|MANF|MANUFACTURED|LOT|BATCH)\b", re.IGNORECASE)


@dataclass(frozen=True)
class RegionCandidate:
    """Ranks one padded pixel ROI from which the service should request focused OCR."""

    label: str
    confidence: float
    box: BoundingBox


@dataclass(frozen=True)
class RegionDetection:
    """Returns full-frame OCR evidence together with candidate panels for re-reading."""

    candidates: tuple[RegionCandidate, ...]
    full_frame_ocr: OcrRun


class DateRegionDetector(Protocol):
    """Permits replacing heuristic localization without changing recognition orchestration."""

    def detect(self, image: Image) -> RegionDetection:
        """Returns ranked date-panel candidates for an OCR-ready image."""


class HeuristicRegionDetector:
    """Uses OCR evidence today because it works before a labelled YOLO dataset exists."""

    def __init__(self, ocr_engine: OcrEngine) -> None:
        self._ocr_engine = ocr_engine

    def detect(self, image: Image) -> RegionDetection:
        """Expands dates and nearby EXP/MFG/LOT text into padded candidate regions."""

        ocr_run = self._ocr_engine.recognize(image)
        if ocr_run.error is not None:
            return RegionDetection(candidates=(), full_frame_ocr=ocr_run)
        candidates: list[RegionCandidate] = []
        for index, token in enumerate(ocr_run.tokens):
            if not _DATE_PATTERN.search(token.text):
                continue
            context = _nearby_tokens(ocr_run.tokens, index)
            label = _label_for_date(ocr_run.tokens, index)
            confidence = min(1.0, 0.38 + token.confidence * 0.42 + _context_bonus(context))
            candidates.append(
                RegionCandidate(
                    label=label,
                    confidence=confidence,
                    box=_pad_box(_union_boxes(context), image.shape[1], image.shape[0]),
                )
            )
        if not candidates:
            candidates.extend(_keyword_candidates(ocr_run.tokens, image.shape[1], image.shape[0]))
        return RegionDetection(
            candidates=tuple(sorted(candidates, key=lambda item: item.confidence, reverse=True)[:5]),
            full_frame_ocr=ocr_run,
        )


class YoloRegionDetector:
    """Reserves the trained detector seam until the project has a versioned ONNX model."""

    model_path = "backend/service/models/date_region_yolov8.onnx"
    input_size = (640, 640)
    output_format = "[N, 6]: x1, y1, x2, y2, objectness, class_id"

    def detect(self, image: Image) -> RegionDetection:
        """Fails explicitly so an absent research model cannot silently become a heuristic."""

        del image
        raise NotImplementedError(
            "YoloRegionDetector requires backend/service/models/date_region_yolov8.onnx; "
            "input is 640x640 RGB and output must be [N, 6]: x1, y1, x2, y2, objectness, class_id."
        )


def _nearby_tokens(tokens: tuple[OcrToken, ...], index: int) -> tuple[OcrToken, ...]:
    start = max(0, index - 2)
    end = min(len(tokens), index + 3)
    return tokens[start:end]


def _label_for_date(tokens: tuple[OcrToken, ...], date_index: int) -> str:
    keyword_tokens = [
        (abs(index - date_index), token.text.upper())
        for index, token in enumerate(tokens)
        if _KEYWORD_PATTERN.search(token.text)
    ]
    if not keyword_tokens:
        return "expiry_date_region"
    _, context = min(keyword_tokens, key=lambda item: item[0])
    if "EXP" in context or "BEST" in context:
        return "expiry_date_region"
    if "MFG" in context or "MANF" in context:
        return "manufacturing_date_region"
    return "batch_region"


def _context_bonus(tokens: tuple[OcrToken, ...]) -> float:
    return 0.18 if _KEYWORD_PATTERN.search(" ".join(token.text for token in tokens)) else 0.0


def _union_boxes(tokens: tuple[OcrToken, ...]) -> BoundingBox:
    left = min(token.box.left for token in tokens)
    top = min(token.box.top for token in tokens)
    right = max(token.box.left + token.box.width for token in tokens)
    bottom = max(token.box.top + token.box.height for token in tokens)
    return BoundingBox(left, top, right - left, bottom - top)


def _pad_box(box: BoundingBox, width: int, height: int) -> BoundingBox:
    horizontal_padding = max(12, int(box.width * 0.35))
    vertical_padding = max(12, int(box.height * 1.25))
    left = max(0, box.left - horizontal_padding)
    top = max(0, box.top - vertical_padding)
    right = min(width, box.left + box.width + horizontal_padding)
    bottom = min(height, box.top + box.height + vertical_padding)
    return BoundingBox(left, top, max(1, right - left), max(1, bottom - top))


def _keyword_candidates(tokens: tuple[OcrToken, ...], width: int, height: int) -> list[RegionCandidate]:
    candidates: list[RegionCandidate] = []
    for token in tokens:
        if _KEYWORD_PATTERN.search(token.text):
            candidates.append(
                RegionCandidate(
                    label=_label_for_date((token,), 0),
                    confidence=min(0.72, 0.35 + token.confidence * 0.35),
                    box=_pad_box(token.box, width, height),
                )
            )
    return candidates
