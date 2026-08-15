"""Tests for schema validation, reproducible hashing, and SKU-safe splits."""

from __future__ import annotations

import copy
import json
import shutil
import sys
import unittest
from pathlib import Path
from uuid import uuid4

REPOSITORY_ROOT = Path(__file__).resolve().parents[2]
TEST_TEMP_ROOT = REPOSITORY_ROOT / "build" / "dataset-tests"
if str(REPOSITORY_ROOT) not in sys.path:
    sys.path.insert(0, str(REPOSITORY_ROOT))

from dataset.tools.build_manifest import build_manifest


class BuildManifestTest(unittest.TestCase):
    """Keeps dataset splits reproducible and prevents frame-level leakage by SKU."""

    def test_manifest_is_stable_and_keeps_each_sku_in_one_split(self) -> None:
        root = self._new_root()
        photos = root / "photos"
        labels = root / "labels"
        photos.mkdir()
        labels.mkdir()
        for name in ("a1.jpg", "a2.jpg", "b1.jpg"):
            (photos / name).write_bytes(b"jpeg-placeholder")
        source = json.loads((REPOSITORY_ROOT / "dataset/schema/example-label.json").read_text(encoding="utf-8"))
        records = [
            _record(source, "a1", "sku-a", "a1.jpg"),
            _record(source, "a2", "sku-a", "a2.jpg"),
            _record(source, "b1", "sku-b", "b1.jpg"),
        ]
        (labels / "labels.jsonl").write_text("\n".join(json.dumps(record) for record in records) + "\n", encoding="utf-8")
        schema = REPOSITORY_ROOT / "dataset/schema/label.schema.json"
        first = build_manifest(photos, labels, schema, seed=8)
        second = build_manifest(photos, labels, schema, seed=8)
        self.assertEqual(first["manifest_hash"], second["manifest_hash"])
        sku_splits: dict[str, set[str]] = {}
        for sample in first["samples"]:
            sku_splits.setdefault(sample["sku_id"], set()).add(sample["split"])
        self.assertEqual(len(sku_splits["sku-a"]), 1)
        self.assertEqual(len(sku_splits["sku-b"]), 1)

    def test_unlabelled_photos_fail_loudly(self) -> None:
        root = self._new_root()
        photos = root / "photos"
        labels = root / "labels"
        photos.mkdir()
        labels.mkdir()
        (photos / "labelled.jpg").write_bytes(b"jpeg-placeholder")
        (photos / "unlabelled.jpg").write_bytes(b"jpeg-placeholder")
        source = json.loads((REPOSITORY_ROOT / "dataset/schema/example-label.json").read_text(encoding="utf-8"))
        record = _record(source, "labelled", "sku-a", "labelled.jpg")
        (labels / "labels.jsonl").write_text(json.dumps(record) + "\n", encoding="utf-8")
        schema = REPOSITORY_ROOT / "dataset/schema/label.schema.json"
        with self.assertRaisesRegex(ValueError, "Photos without labels"):
            build_manifest(photos, labels, schema)

    def _new_root(self) -> Path:
        TEST_TEMP_ROOT.mkdir(parents=True, exist_ok=True)
        root = TEST_TEMP_ROOT / uuid4().hex
        root.mkdir()
        self.addCleanup(shutil.rmtree, root, True)
        return root


def _record(source: dict[str, object], sample_id: str, sku_id: str, image_path: str) -> dict[str, object]:
    record = copy.deepcopy(source)
    record["sample_id"] = sample_id
    record["sku_id"] = sku_id
    record["image_path"] = image_path
    record.pop("frames", None)
    return record


if __name__ == "__main__":
    unittest.main()