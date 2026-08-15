"""Offline HTTP test for the local date-panel labelling helper."""

from __future__ import annotations

import copy
import json
import shutil
import sys
import threading
import unittest
from http.server import ThreadingHTTPServer
from pathlib import Path
from urllib.request import Request, urlopen
from uuid import uuid4

from jsonschema import Draft202012Validator, FormatChecker

REPOSITORY_ROOT = Path(__file__).resolve().parents[2]
TEST_TEMP_ROOT = REPOSITORY_ROOT / "build" / "dataset-helper-tests"
if str(REPOSITORY_ROOT) not in sys.path:
    sys.path.insert(0, str(REPOSITORY_ROOT))

from dataset.tools.label_helper import LabelHandler


class LabelHelperTest(unittest.TestCase):
    """Confirms the helper stays local and writes only schema-valid JSONL records."""

    def setUp(self) -> None:
        TEST_TEMP_ROOT.mkdir(parents=True, exist_ok=True)
        self.root = TEST_TEMP_ROOT / uuid4().hex
        self.root.mkdir()
        self.photos = self.root / "photos"
        self.photos.mkdir()
        (self.photos / "sample.jpg").write_bytes(b"jpeg-placeholder")
        self.labels = self.root / "labels.jsonl"
        schema = json.loads((REPOSITORY_ROOT / "dataset/schema/label.schema.json").read_text(encoding="utf-8"))
        self.server = ThreadingHTTPServer(("127.0.0.1", 0), LabelHandler)
        self.server.photos = self.photos.resolve()
        self.server.labels = self.labels.resolve()
        self.server.validator = Draft202012Validator(schema, format_checker=FormatChecker())
        self.thread = threading.Thread(target=self.server.serve_forever, daemon=True)
        self.thread.start()

    def tearDown(self) -> None:
        self.server.shutdown()
        self.server.server_close()
        self.thread.join(timeout=2)
        shutil.rmtree(self.root, ignore_errors=True)

    def test_lists_photos_and_appends_a_schema_valid_label(self) -> None:
        base_url = f"http://127.0.0.1:{self.server.server_port}"
        with urlopen(f"{base_url}/api/photos") as response:
            self.assertEqual(json.loads(response.read()), ["sample.jpg"])
        record = json.loads((REPOSITORY_ROOT / "dataset/schema/example-label.json").read_text(encoding="utf-8"))
        record = copy.deepcopy(record)
        record["sample_id"] = "sample"
        record["image_path"] = "sample.jpg"
        request = Request(
            f"{base_url}/api/labels",
            data=json.dumps(record).encode("utf-8"),
            headers={"Content-Type": "application/json"},
            method="POST",
        )
        with urlopen(request) as response:
            self.assertEqual(response.status, 201)
        saved = json.loads(self.labels.read_text(encoding="utf-8"))
        self.assertEqual(saved["sample_id"], "sample")


if __name__ == "__main__":
    unittest.main()
