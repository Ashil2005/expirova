"""End-to-end classical-CV expiry recognition orchestration."""

from __future__ import annotations

from dataclasses import dataclass
from time import perf_counter
from typing import Literal, Sequence

import cv2
import numpy as np

from .fusion import FusionResult, fuse_frames
from .ocr import OcrEngine, OcrRun, OcrToken
from .preprocess import (
    adaptive_threshold,
    decode_base64_bytes,
    decode_base64_jpeg,
    normalize_exif_orientation,
    preprocess_image,
)
from .regions import DateRegionDetector, RegionCandidate

Image = np.ndarray
PipelineCondition = Literal["baseline", "enhanced", "enhanced_fused"]


@dataclass(frozen=True)
class DetectedRegion:
    """Makes selected source regions serializable without exposing server image data."""

    label: str
    confidence: float
    normalized_bounds: tuple[float, float, float, float]


@dataclass(frozen=True)
class RecognitionOutcome:
    """Provides contract fields plus transparent processing facts for later evaluation."""

    raw_text: str
    confidence: float
    regions: tuple[DetectedRegion, ...]
    processing_path: str
    processing_metadata: dict[str, object]


class RecognitionPipeline:
    """Keeps real image processing replaceable while callers retain a stable response shape."""

    def __init__(self, ocr_engine: OcrEngine, region_detector: DateRegionDetector) -> None:
        self._ocr_engine = ocr_engine
        self._region_detector = region_detector

    def recognize(
        self,
        encoded_frames: Sequence[str],
        condition: PipelineCondition = "enhanced_fused",
    ) -> RecognitionOutcome:
        """Recovers OCR evidence from one or more camera frames without trained date models."""

        started_at = perf_counter()
        decoded, decode_errors = _decode_frames(encoded_frames)
        timings = {"decode_ms": _elapsed_ms(started_at)}
        if not decoded:
            return _no_read_outcome(timings, len(encoded_frames), decode_errors)

        prepared_at = perf_counter()
        ocr_image, thresholded, fusion, glare_fractions = _prepare_images(decoded, condition)
        timings["preprocess_ms"] = _elapsed_ms(prepared_at)

        detect_at = perf_counter()
        detection = self._region_detector.detect(ocr_image)
        timings["detect_regions_ms"] = _elapsed_ms(detect_at)
        if detection.full_frame_ocr.error is not None:
            return _no_read_outcome(
                timings,
                len(encoded_frames),
                decode_errors,
                ocr_error=detection.full_frame_ocr.error.code,
                frames_decoded=len(decoded),
                fusion=fusion,
                glare_fractions=glare_fractions,
                detector=type(self._region_detector).__name__,
                ocr_engine=detection.full_frame_ocr.engine,
            )

        region_at = perf_counter()
        runs = _read_regions(
            detection.candidates,
            ocr_image,
            thresholded,
            self._ocr_engine,
        )
        timings["focused_ocr_ms"] = _elapsed_ms(region_at)
        selected_runs = runs or (detection.full_frame_ocr,)
        evidence = _unique_tokens(token for run in selected_runs for token in run.tokens)
        raw_text = " ".join(token.text for token in evidence) or "NO_READ"
        regions = tuple(_normalize_region(region, ocr_image) for region in detection.candidates)
        confidence = _confidence(evidence, regions)
        metadata: dict[str, object] = {
            "stage_timings_ms": timings,
            "frames_received": len(encoded_frames),
            "frames_decoded": len(decoded),
            "frames_used": fusion.frames_used if fusion is not None else 1,
            "aligned_frames": fusion.aligned_frames if fusion is not None else 1,
            "detector": type(self._region_detector).__name__,
            "ocr_engine": detection.full_frame_ocr.engine,
            "region_count": len(regions),
            "mean_glare_fraction": round(sum(glare_fractions) / len(glare_fractions), 6),
            "decode_errors": decode_errors,
        }
        return RecognitionOutcome(
            raw_text=raw_text,
            confidence=confidence,
            regions=regions,
            processing_path=f"classical-cv:{condition}+{type(self._region_detector).__name__}+{detection.full_frame_ocr.engine}",
            processing_metadata=metadata,
        )


def _decode_frames(encoded_frames: Sequence[str]) -> tuple[list[Image], list[str]]:
    decoded: list[Image] = []
    errors: list[str] = []
    for index, encoded in enumerate(encoded_frames):
        try:
            jpeg_bytes = decode_base64_bytes(encoded)
            fallback = decode_base64_jpeg(encoded)
            decoded.append(normalize_exif_orientation(jpeg_bytes, fallback))
        except ValueError as error:
            errors.append(f"frame_{index}:{error}")
    return decoded, errors


def _prepare_images(
    frames: Sequence[Image],
    condition: PipelineCondition,
) -> tuple[Image, Image, FusionResult | None, list[float]]:
    if condition == "baseline":
        gray = cv2.cvtColor(frames[0], cv2.COLOR_BGR2GRAY)
        return frames[0], _to_bgr(gray), None, [0.0]
    variants = [preprocess_image(frame) for frame in frames]
    if condition == "enhanced":
        return (
            _to_bgr(variants[0].enhanced),
            _to_bgr(variants[0].thresholded),
            None,
            [variants[0].glare_fraction],
        )
    fusion = fuse_frames([variant.enhanced for variant in variants])
    return (
        _to_bgr(fusion.image),
        _to_bgr(adaptive_threshold(fusion.image)),
        fusion,
        [variant.glare_fraction for variant in variants],
    )


def _to_bgr(image: Image) -> Image:
    return image if image.ndim == 3 else cv2.cvtColor(image, cv2.COLOR_GRAY2BGR)


def _read_regions(
    candidates: Sequence[RegionCandidate],
    image: Image,
    thresholded: Image,
    ocr_engine: OcrEngine,
) -> tuple[OcrRun, ...]:
    runs: list[OcrRun] = []
    for candidate in candidates:
        roi = _crop(image, candidate)
        threshold_roi = _crop(thresholded, candidate)
        variants = (ocr_engine.recognize(roi), ocr_engine.recognize(threshold_roi))
        best = max(variants, key=_run_quality)
        if best.error is None and best.tokens:
            runs.append(best)
    return tuple(runs)


def _crop(image: Image, candidate: RegionCandidate) -> Image:
    box = candidate.box
    return image[box.top : box.top + box.height, box.left : box.left + box.width].copy()


def _run_quality(run: OcrRun) -> float:
    if run.error is not None:
        return -1.0
    return sum(token.confidence for token in run.tokens)


def _unique_tokens(tokens: object) -> tuple[OcrToken, ...]:
    unique: list[OcrToken] = []
    seen: set[str] = set()
    for token in tokens:  # type: ignore[union-attr]
        if token.text not in seen:
            seen.add(token.text)
            unique.append(token)
    return tuple(unique)


def _normalize_region(region: RegionCandidate, image: Image) -> DetectedRegion:
    height, width = image.shape[:2]
    box = region.box
    return DetectedRegion(
        label=region.label,
        confidence=region.confidence,
        normalized_bounds=(
            round(box.left / width, 6),
            round(box.top / height, 6),
            round(box.width / width, 6),
            round(box.height / height, 6),
        ),
    )


def _confidence(tokens: Sequence[OcrToken], regions: Sequence[DetectedRegion]) -> float:
    if not tokens:
        return 0.0
    token_confidence = sum(token.confidence for token in tokens) / len(tokens)
    region_confidence = max((region.confidence for region in regions), default=0.35)
    return round(min(1.0, token_confidence * (0.55 + region_confidence * 0.45)), 4)


def _no_read_outcome(
    timings: dict[str, float],
    frames_received: int,
    decode_errors: Sequence[str],
    *,
    ocr_error: str | None = None,
    frames_decoded: int = 0,
    fusion: FusionResult | None = None,
    glare_fractions: Sequence[float] = (),
    detector: str = "NoneType",
    ocr_engine: str | None = None,
) -> RecognitionOutcome:
    metadata: dict[str, object] = {
        "stage_timings_ms": timings,
        "frames_received": frames_received,
        "frames_decoded": frames_decoded,
        "frames_used": fusion.frames_used if fusion is not None else min(1, frames_decoded),
        "aligned_frames": fusion.aligned_frames if fusion is not None else 0,
        "detector": detector,
        "region_count": 0,
        "decode_errors": list(decode_errors),
        "ocr_error": ocr_error,
        "ocr_engine": ocr_engine,
        "mean_glare_fraction": round(sum(glare_fractions) / len(glare_fractions), 6) if glare_fractions else 0.0,
    }
    return RecognitionOutcome(
        raw_text="NO_READ",
        confidence=0.0,
        regions=(),
        processing_path="classical-cv:no-readable-text",
        processing_metadata=metadata,
    )


def _elapsed_ms(started_at: float) -> float:
    return round((perf_counter() - started_at) * 1000, 3)
