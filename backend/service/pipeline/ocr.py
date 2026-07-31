"""OCR boundary that keeps model availability failures out of HTTP handlers."""

from __future__ import annotations

from collections.abc import Mapping, Sequence
from dataclasses import dataclass
from typing import Protocol

import numpy as np

Image = np.ndarray


@dataclass(frozen=True)
class BoundingBox:
    """Represents OCR evidence in source-image pixel coordinates."""

    left: int
    top: int
    width: int
    height: int


@dataclass(frozen=True)
class OcrToken:
    """Keeps token confidence and location so date regions can be ranked later."""

    text: str
    confidence: float
    box: BoundingBox


@dataclass(frozen=True)
class OcrError:
    """Describes a recoverable OCR issue instead of allowing model errors to crash a scan."""

    code: str
    message: str


@dataclass(frozen=True)
class OcrRun:
    """Carries either token evidence or a typed reason that it could not be recovered."""

    tokens: tuple[OcrToken, ...]
    engine: str
    error: OcrError | None = None


class OcrEngine(Protocol):
    """Allows CI and offline development to avoid loading OCR model weights."""

    def recognize(self, image: Image) -> OcrRun:
        """Returns detected tokens or a typed error for one image variant."""


class FakeOcrEngine:
    """Provides deterministic date evidence so pipeline tests never download model weights."""

    def __init__(self, tokens: Sequence[OcrToken] | None = None) -> None:
        self._tokens = tuple(
            tokens
            or (
                OcrToken("EXP", 0.98, BoundingBox(12, 14, 42, 16)),
                OcrToken("31/08/2027", 0.96, BoundingBox(60, 14, 110, 16)),
            )
        )

    def recognize(self, image: Image) -> OcrRun:
        """Returns fixed evidence because deterministic fixtures make CI diagnosis repeatable."""

        del image
        return OcrRun(tokens=self._tokens, engine="fake")


class PaddleOcrEngine:
    """Lazily loads PaddleOCR so service startup remains reliable without model cache access."""

    def __init__(self) -> None:
        self._engine: object | None = None
        self._load_error: OcrError | None = None

    def recognize(self, image: Image) -> OcrRun:
        """Runs the published PaddleOCR 3.x `predict` API and normalizes its token output."""

        engine = self._get_engine()
        if engine is None:
            return OcrRun(tokens=(), engine="paddleocr", error=self._load_error)
        try:
            results = engine.predict(
                image,
                use_doc_orientation_classify=False,
                use_doc_unwarping=False,
                use_textline_orientation=False,
            )
            tokens = tuple(_parse_paddle_result(result) for result in results)
            flattened = tuple(token for group in tokens for token in group)
            return OcrRun(tokens=flattened, engine="paddleocr")
        except Exception as error:
            return OcrRun(
                tokens=(),
                engine="paddleocr",
                error=OcrError("paddle_prediction_failed", str(error)),
            )

    def _get_engine(self) -> object | None:
        if self._engine is not None or self._load_error is not None:
            return self._engine
        try:
            from paddleocr import PaddleOCR

            self._engine = PaddleOCR(
                lang="en",
                ocr_version="PP-OCRv5",
                device="cpu",
                engine="paddle",
                enable_hpi=False,
                enable_mkldnn=False,
                enable_cinn=False,
                use_doc_orientation_classify=False,
                use_doc_unwarping=False,
                use_textline_orientation=False,
            )
        except ImportError as error:
            self._load_error = OcrError("paddle_import_failed", str(error))
        except Exception as error:
            self._load_error = OcrError("paddle_initialization_failed", str(error))
        return self._engine


def _parse_paddle_result(result: object) -> tuple[OcrToken, ...]:
    payload = _result_mapping(result)
    texts = payload.get("rec_texts", ())
    scores = payload.get("rec_scores", ())
    polygons = payload.get("rec_polys", ())
    if not isinstance(texts, Sequence) or not isinstance(scores, Sequence) or not isinstance(polygons, Sequence):
        return ()
    tokens: list[OcrToken] = []
    for text, score, polygon in zip(texts, scores, polygons, strict=False):
        if not isinstance(text, str) or not text.strip():
            continue
        box = _polygon_box(polygon)
        if box is None:
            continue
        tokens.append(OcrToken(text.strip(), _clamp_score(score), box))
    return tuple(tokens)


def _result_mapping(result: object) -> Mapping[str, object]:
    if isinstance(result, Mapping):
        return result
    serialized = getattr(result, "json", None)
    if callable(serialized):
        serialized = serialized()
    if isinstance(serialized, Mapping):
        nested = serialized.get("res")
        return nested if isinstance(nested, Mapping) else serialized
    return {}


def _polygon_box(polygon: object) -> BoundingBox | None:
    try:
        points = np.asarray(polygon, dtype=np.float32).reshape(-1, 2)
    except (TypeError, ValueError):
        return None
    if len(points) < 2:
        return None
    left, top = np.floor(points.min(axis=0)).astype(int)
    right, bottom = np.ceil(points.max(axis=0)).astype(int)
    return BoundingBox(int(left), int(top), max(1, int(right - left)), max(1, int(bottom - top)))


def _clamp_score(value: object) -> float:
    try:
        return max(0.0, min(1.0, float(value)))
    except (TypeError, ValueError):
        return 0.0
