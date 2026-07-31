"""Run Expiro's real recognition pipeline over a folder or grouped-frame manifest."""

from __future__ import annotations

import argparse
import base64
import json
import os
import sys
from pathlib import Path
from typing import Iterator

SERVICE_ROOT = Path(__file__).resolve().parents[1]
if str(SERVICE_ROOT) not in sys.path:
    sys.path.insert(0, str(SERVICE_ROOT))

from app.factory import create_recognition_pipeline

IMAGE_SUFFIXES = {".jpg", ".jpeg", ".png", ".webp"}


def main() -> int:
    """Processes samples and writes one auditable recognition result per JSONL line."""

    arguments = _parse_arguments()
    os.environ["EXPIRO_OCR_ENGINE"] = arguments.ocr_engine
    pipeline = create_recognition_pipeline()
    output_path = Path(arguments.output)
    output_path.parent.mkdir(parents=True, exist_ok=True)
    with output_path.open("w", encoding="utf-8") as output:
        for sample in _iter_samples(Path(arguments.input), Path(arguments.photos_root) if arguments.photos_root else None):
            output.write(json.dumps(_process_sample(pipeline, sample, arguments.condition), sort_keys=True) + "\n")
    return 0


def _parse_arguments() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--input", required=True, help="Image file, image folder, JSON, or JSONL manifest.")
    parser.add_argument("--output", required=True, help="Destination JSONL result file.")
    parser.add_argument("--photos-root", help="Root for relative image paths in a manifest.")
    parser.add_argument(
        "--condition",
        required=True,
        choices=("baseline", "enhanced", "enhanced_fused"),
        help="Evaluation condition to execute.",
    )
    parser.add_argument(
        "--ocr-engine",
        choices=("paddle", "fake"),
        default="paddle",
        help="Use fake only for CI or interface tests; production runs use PaddleOCR.",
    )
    return parser.parse_args()


def _iter_samples(input_path: Path, photos_root: Path | None = None) -> Iterator[dict[str, object]]:
    if input_path.is_dir():
        for image_path in sorted(path for path in input_path.rglob("*") if path.suffix.lower() in IMAGE_SUFFIXES):
            yield {"sample_id": image_path.stem, "image_path": str(image_path)}
        return
    if input_path.suffix.lower() in IMAGE_SUFFIXES:
        yield {"sample_id": input_path.stem, "image_path": str(input_path)}
        return
    records = _read_manifest(input_path)
    for record in records:
        yield _resolve_manifest_paths(record, photos_root.resolve() if photos_root else input_path.parent)


def _read_manifest(path: Path) -> list[dict[str, object]]:
    text = path.read_text(encoding="utf-8")
    if path.suffix.lower() == ".jsonl":
        return [json.loads(line) for line in text.splitlines() if line.strip()]
    data = json.loads(text)
    records = data.get("samples", data) if isinstance(data, dict) else data
    if not isinstance(records, list):
        raise ValueError("Manifest must be a JSON array, a {samples: []} object, or JSONL.")
    return records


def _resolve_manifest_paths(record: dict[str, object], manifest_root: Path) -> dict[str, object]:
    resolved = dict(record)
    frames = record.get("frames")
    if isinstance(frames, list):
        resolved["frames"] = [str((manifest_root / str(item)).resolve()) for item in frames]
    elif "image_path" in record:
        resolved["image_path"] = str((manifest_root / str(record["image_path"])).resolve())
    elif "path" in record:
        resolved["image_path"] = str((manifest_root / str(record["path"])).resolve())
    else:
        raise ValueError("Manifest record needs image_path, path, or frames.")
    return resolved


def _process_sample(pipeline: object, sample: dict[str, object], condition: str) -> dict[str, object]:
    paths = sample.get("frames")
    image_paths = [Path(path) for path in paths] if isinstance(paths, list) else [Path(str(sample["image_path"]))]
    result: dict[str, object] = {
        "sample_id": str(sample.get("sample_id", image_paths[0].stem)),
        "sku_id": sample.get("sku_id"),
        "condition": condition,
        "input_frames": [str(path) for path in image_paths],
    }
    try:
        payloads = [base64.b64encode(path.read_bytes()).decode("ascii") for path in image_paths]
        outcome = pipeline.recognize(payloads, condition=condition)
        result.update(
            {
                "raw_text": outcome.raw_text,
                "confidence": outcome.confidence,
                "processing_path": outcome.processing_path,
                "processing_metadata": outcome.processing_metadata,
                "regions": [region.__dict__ for region in outcome.regions],
            }
        )
    except (OSError, ValueError) as error:
        result["error"] = str(error)
    return result


if __name__ == "__main__":
    raise SystemExit(main())
