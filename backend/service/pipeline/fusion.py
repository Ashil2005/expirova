"""Alignment and statistical fusion for short package-image bursts."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Sequence

import cv2
import numpy as np

Image = np.ndarray


@dataclass(frozen=True)
class FusionResult:
    """Records the retained evidence so recognition output remains auditable."""

    image: Image
    sharpness_scores: tuple[float, ...]
    frames_used: int
    aligned_frames: int


def sharpness_score(image: Image) -> float:
    """Uses Laplacian variance because blurred frames cannot add useful characters."""

    gray = _to_gray(image)
    return float(cv2.Laplacian(gray, cv2.CV_64F).var())


def fuse_frames(frames: Sequence[Image]) -> FusionResult:
    """Aligns usable frames and median-fuses pixels to reduce noise and transient glare."""

    if not frames:
        raise ValueError("At least one frame is required for fusion.")
    scores = tuple(sharpness_score(frame) for frame in frames)
    retained = _retain_usable_frames(frames, scores)
    reference_index = max(retained, key=lambda index: scores[index])
    reference = frames[reference_index]
    aligned: list[Image] = [reference]
    aligned_count = 1
    for index in retained:
        if index == reference_index:
            continue
        candidate, was_aligned = align_to_reference(reference, frames[index])
        aligned.append(candidate)
        aligned_count += int(was_aligned)
    fused = np.median(np.stack(aligned, axis=0), axis=0).astype(np.uint8)
    return FusionResult(
        image=fused,
        sharpness_scores=scores,
        frames_used=len(aligned),
        aligned_frames=aligned_count,
    )


def align_to_reference(reference: Image, candidate: Image) -> tuple[Image, bool]:
    """Uses ECC translation alignment, returning the untouched frame when registration fails."""

    if reference.shape != candidate.shape:
        return candidate.copy(), False
    reference_gray = _to_gray(reference).astype(np.float32) / 255.0
    candidate_gray = _to_gray(candidate).astype(np.float32) / 255.0
    warp = np.eye(2, 3, dtype=np.float32)
    try:
        cv2.findTransformECC(
            reference_gray,
            candidate_gray,
            warp,
            cv2.MOTION_TRANSLATION,
            (cv2.TERM_CRITERIA_EPS | cv2.TERM_CRITERIA_COUNT, 40, 1e-5),
        )
        return (
            cv2.warpAffine(
                candidate,
                warp,
                (reference.shape[1], reference.shape[0]),
                flags=cv2.INTER_LINEAR | cv2.WARP_INVERSE_MAP,
                borderMode=cv2.BORDER_REPLICATE,
            ),
            True,
        )
    except cv2.error:
        return candidate.copy(), False


def _retain_usable_frames(frames: Sequence[Image], scores: Sequence[float]) -> list[int]:
    best = max(scores)
    if best <= 0:
        return [0]
    minimum = best * 0.25
    retained = [index for index, score in enumerate(scores) if score >= minimum]
    return retained or [int(np.argmax(scores))]


def _to_gray(image: Image) -> Image:
    if image.ndim == 2:
        return image
    return cv2.cvtColor(image, cv2.COLOR_BGR2GRAY)
