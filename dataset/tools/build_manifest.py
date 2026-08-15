"""Validate Expiro labels and create a reproducible train/val/test manifest by SKU."""

from __future__ import annotations

import argparse
import hashlib
import json
import random
from collections import defaultdict
from pathlib import Path
from typing import Iterable

from jsonschema import Draft202012Validator, FormatChecker

IMAGE_SUFFIXES = {".jpg", ".jpeg", ".png", ".webp"}


def build_manifest(
    photos_directory: Path,
    labels_location: Path,
    schema_path: Path,
    *,
    seed: int = 17,
    ratios: tuple[float, float, float] = (0.7, 0.15, 0.15),
) -> dict[str, object]:
    """Returns a schema-validated manifest whose samples never split one SKU across sets."""

    _validate_ratios(ratios)
    photos_directory = photos_directory.resolve()
    available_images = {
        path.relative_to(photos_directory).as_posix()
        for path in photos_directory.rglob("*")
        if path.is_file() and path.suffix.lower() in IMAGE_SUFFIXES
    }
    validator = _load_validator(schema_path)
    labels = list(_read_labels(labels_location))
    samples = _validate_samples(labels, validator, photos_directory, available_images)
    missing = available_images - {str(sample["image_path"]) for sample in samples}
    if missing:
        raise ValueError(f"Photos without labels: {', '.join(sorted(missing))}")
    assigned = _assign_sku_splits(samples, ratios, seed)
    payload: dict[str, object] = {
        "schema_version": "expiro.dataset.manifest.v1",
        "seed": seed,
        "split_unit": "sku_id",
        "ratios": {"train": ratios[0], "val": ratios[1], "test": ratios[2]},
        "samples": assigned,
    }
    payload["manifest_hash"] = _stable_hash(payload)
    return payload


def write_manifest(output_path: Path, manifest: dict[str, object]) -> None:
    """Writes sorted JSON so the same labels, seed, and ratios always produce the same hash."""

    output_path.parent.mkdir(parents=True, exist_ok=True)
    output_path.write_text(json.dumps(manifest, indent=2, sort_keys=True) + "\n", encoding="utf-8")


def main() -> int:
    """Builds a validated manifest from CLI paths without silently ignoring missing labels."""

    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--photos", required=True, type=Path)
    parser.add_argument("--labels", required=True, type=Path)
    parser.add_argument("--output", required=True, type=Path)
    parser.add_argument("--schema", type=Path, default=Path("dataset/schema/label.schema.json"))
    parser.add_argument("--seed", type=int, default=17)
    parser.add_argument("--train-ratio", type=float, default=0.7)
    parser.add_argument("--val-ratio", type=float, default=0.15)
    parser.add_argument("--test-ratio", type=float, default=0.15)
    arguments = parser.parse_args()
    manifest = build_manifest(
        arguments.photos,
        arguments.labels,
        arguments.schema,
        seed=arguments.seed,
        ratios=(arguments.train_ratio, arguments.val_ratio, arguments.test_ratio),
    )
    write_manifest(arguments.output, manifest)
    print(f"Wrote {len(manifest['samples'])} samples with hash {manifest['manifest_hash']}")
    return 0


def _load_validator(schema_path: Path) -> Draft202012Validator:
    schema = json.loads(schema_path.read_text(encoding="utf-8"))
    return Draft202012Validator(schema, format_checker=FormatChecker())


def _read_labels(location: Path) -> Iterable[dict[str, object]]:
    paths = [location] if location.is_file() else sorted(location.rglob("*.json")) + sorted(location.rglob("*.jsonl"))
    if not paths:
        raise ValueError(f"No JSON or JSONL labels found at {location}.")
    for path in paths:
        text = path.read_text(encoding="utf-8")
        if path.suffix == ".jsonl":
            for line in text.splitlines():
                if line.strip():
                    yield json.loads(line)
        else:
            payload = json.loads(text)
            if isinstance(payload, list):
                yield from payload
            elif isinstance(payload, dict):
                yield payload
            else:
                raise ValueError(f"Label file {path} is not a JSON object or list.")


def _validate_samples(
    labels: list[dict[str, object]],
    validator: Draft202012Validator,
    photos_directory: Path,
    available_images: set[str],
) -> list[dict[str, object]]:
    samples: list[dict[str, object]] = []
    seen_ids: set[str] = set()
    for label in labels:
        errors = sorted(validator.iter_errors(label), key=lambda error: list(error.path))
        if errors:
            raise ValueError(f"Invalid label {label.get('sample_id', '<unknown>')}: {errors[0].message}")
        sample_id = str(label["sample_id"])
        if sample_id in seen_ids:
            raise ValueError(f"Duplicate sample_id: {sample_id}")
        seen_ids.add(sample_id)
        image_path = _safe_relative_path(str(label["image_path"]), photos_directory)
        if image_path not in available_images:
            raise ValueError(f"Label {sample_id} references missing photo: {image_path}")
        copy = dict(label)
        copy["image_path"] = image_path
        if "frames" in copy:
            copy["frames"] = [_safe_relative_path(str(frame), photos_directory) for frame in copy["frames"]]
            missing_frames = set(copy["frames"]) - available_images
            if missing_frames:
                raise ValueError(f"Label {sample_id} references missing frames: {sorted(missing_frames)}")
        samples.append(copy)
    return sorted(samples, key=lambda sample: str(sample["sample_id"]))


def _safe_relative_path(value: str, photos_directory: Path) -> str:
    candidate = (photos_directory / value).resolve()
    try:
        return candidate.relative_to(photos_directory).as_posix()
    except ValueError as error:
        raise ValueError(f"Photo path escapes --photos: {value}") from error


def _assign_sku_splits(
    samples: list[dict[str, object]],
    ratios: tuple[float, float, float],
    seed: int,
) -> list[dict[str, object]]:
    groups: dict[str, list[dict[str, object]]] = defaultdict(list)
    for sample in samples:
        groups[str(sample["sku_id"])].append(sample)
    split_names = ("train", "val", "test")
    targets = dict(zip(split_names, (len(samples) * ratio for ratio in ratios), strict=True))
    assigned_counts = dict.fromkeys(split_names, 0)
    sku_ids = sorted(groups)
    random.Random(seed).shuffle(sku_ids)
    assigned: list[dict[str, object]] = []
    for sku_id in sku_ids:
        split = max(split_names, key=lambda name: (targets[name] - assigned_counts[name], -assigned_counts[name]))
        for sample in groups[sku_id]:
            copied = dict(sample)
            copied["split"] = split
            assigned.append(copied)
            assigned_counts[split] += 1
    return sorted(assigned, key=lambda sample: str(sample["sample_id"]))


def _stable_hash(payload: dict[str, object]) -> str:
    encoded = json.dumps(payload, separators=(",", ":"), sort_keys=True).encode("utf-8")
    return hashlib.sha256(encoded).hexdigest()


def _validate_ratios(ratios: tuple[float, float, float]) -> None:
    if any(ratio <= 0 for ratio in ratios) or abs(sum(ratios) - 1.0) > 1e-9:
        raise ValueError("Train, validation, and test ratios must be positive and sum to 1.0.")


if __name__ == "__main__":
    raise SystemExit(main())
