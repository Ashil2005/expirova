# Expiro Delivery Roadmap

This is the dependency-ordered work remaining after the Phase 9 service and dataset-tooling pass. Size is per developer: **S** <=2 days, **M** 3-5 days, **L** 1-2 weeks, **XL** >2 weeks. Start from `docs/ENVIRONMENT.md`, read `docs/STATE.md`, and update that state report whenever a claim becomes verified or disproven.

## Current recognition baseline

`backend/service` is real classical CV plus pre-trained PaddleOCR, not a fixture. It accepts the unchanged `openapi.yaml` request shape (barcode, five-to-ten base64 JPEG frames, optional template) and returns Flutter-compatible `barcode`, `raw_text`, `confidence`, `regions`, and `processing_path`, plus additive metadata. It currently uses heuristic date regions; no trained detector, real-product result, deployed endpoint, or accuracy claim exists.

`backend/mock` remains a required deterministic fallback for offline development. Do not remove it or change `openapi.yaml` without a backward-compatible contract decision.

## 1. Complete the physical-phone smoke test - S

**Goal:** Establish the first actual Android device evidence before adding mobile features.

**Files touched:** `docs/DEVICE-SMOKE-TEST.md`, `docs/STATE.md`, `docs/BACKLOG.md` if a defect is found, and only focused code/tests needed to fix a reproduced defect.

**Acceptance criteria:** Record pass/fail for install, permissions, preview, guidance, barcode, burst, on-device OCR, USB `adb reverse` local service escalation, confirmation, inventory persistence, restart persistence, reminder scheduling/reboot, and diagnostics. Include device model, Android version, backend URL, and failures. Also track open device-readiness items in `docs/BACKLOG.md` (camera analyzer ~5fps throttle for GC churn, camera HAL 1280x720 three-use-case stream config, and `android:enableOnBackInvokedCallback`).

**Verification:**

```powershell
adb reverse tcp:8000 tcp:8000
flutter run --flavor dev --dart-define=FLAVOR=dev --dart-define=API_BASE_URL=http://127.0.0.1:8000 --dart-define=ENABLE_FIREBASE=false
flutter test integration_test/scan_flow_test.dart
```

Re-run `adb reverse tcp:8000 tcp:8000` after every USB replug (LAN IP + firewall does not work on this workstation; `10.0.2.2` is emulator-only). Use a physical phone for camera/ML Kit/notification claims. An emulator is not evidence for those paths.

## 2. Collect and label the real product dataset - L

**Goal:** Produce the SKU-held-out ground truth required for the research comparison.

**Files touched:** external `data/photos/` and `data/labels/` (never Git), `dataset/schema/label.schema.json`, `dataset/tools/label_helper.py`, `dataset/tools/build_manifest.py`, `docs/DATA-COLLECTION.md`, `docs/STATE.md`.

**Acceptance criteria:** Meet the pilot and main SKU/instance targets in `docs/DATA-COLLECTION.md`; every image is schema-valid, every image has a label, each date panel has a normalized box, and train/val/test assign each SKU to exactly one split. Record the resulting manifest hash.

**Verification:**

```powershell
backend\service\.venv\Scripts\python.exe dataset\tools\build_manifest.py --photos data\photos --labels data\labels\labels.jsonl --output data\manifests\expiro-v1.json
backend\service\.venv\Scripts\python.exe -m unittest discover -s dataset\tests -v
```

## 3. Benchmark the existing classical pipeline - M

**Goal:** Establish baseline, enhanced, and enhanced-fused results before training a model or adding super-resolution.

**Files touched:** external result files, `backend/service/tools/run_pipeline.py`, `backend/service/tools/evaluate.py`, `docs/EVALUATION.md`, `docs/STATE.md`.

**Acceptance criteria:** Run the same SKU-held-out samples for `baseline`, `enhanced`, and `enhanced_fused`; attach normalized post-validation dates/classes; publish CER, date exact match, EXP/MFG precision/recall/F1, full confusion matrix, SKU-bootstrap intervals, per-stage latency, and failures by degradation tag. Do not select parameters using test SKUs.

**Verification:**

```powershell
backend\service\.venv\Scripts\python.exe backend\service\tools\run_pipeline.py --input data\manifests\expiro-v1.json --photos-root data\photos --output results\baseline.jsonl --condition baseline
backend\service\.venv\Scripts\python.exe backend\service\tools\run_pipeline.py --input data\manifests\expiro-v1.json --photos-root data\photos --output results\enhanced.jsonl --condition enhanced
backend\service\.venv\Scripts\python.exe backend\service\tools\run_pipeline.py --input data\manifests\expiro-v1.json --photos-root data\photos --output results\fused.jsonl --condition enhanced_fused
backend\service\.venv\Scripts\python.exe backend\service\tools\evaluate.py --predictions results\fused.jsonl --labels data\labels\labels.jsonl --report results\fused.md --csv results\fused.csv
```

## Real Recognition Backend - the research contribution

### 4. Tune the OpenCV chain against validation data - M

**Goal:** Calibrate the implemented denoise, CLAHE, compact-glare suppression, perspective correction, sharpening, and adaptive threshold steps rather than treating their current constants as final.

**Files touched:** `backend/service/pipeline/preprocess.py`, `backend/service/tests/test_preprocess.py`, experiment config/results outside Git, `docs/EVALUATION.md`.

**Acceptance criteria:** Tune only on validation SKUs. Report parameters, CER/date-match impact by fade/glare/blur/curve slice, clean-image regressions, and latency. Retain two OCR variants and a safe no-op geometry fallback. Add a synthetic regression for every tuned failure mode.

**Verification:**

```powershell
Push-Location backend/service
$env:EXPIRO_OCR_ENGINE = 'fake'
.\.venv\Scripts\python.exe -m unittest tests.test_preprocess -v
Pop-Location
Remove-Item Env:EXPIRO_OCR_ENGINE -ErrorAction SilentlyContinue
```

### 5. Validate and improve multi-frame fusion - M

**Goal:** Prove that ECC alignment plus median fusion outperforms best-single-frame evidence without manufacturing detail.

**Files touched:** `backend/service/pipeline/fusion.py`, `backend/service/pipeline/recognition.py`, their tests, and experiment reports outside Git.

**Acceptance criteria:** Compare 1/5/10-frame and best-single-frame cases by SKU and degradation. Preserve sharpness scores, retained-frame count, alignment fallback rate, and per-stage timing. Reject or fix any configuration that improves duplicate frames but harms genuine blur/glare cases.

**Verification:**

```powershell
Push-Location backend/service
$env:EXPIRO_OCR_ENGINE = 'fake'
.\.venv\Scripts\python.exe -m unittest tests.test_fusion tests.test_recognition -v
Pop-Location
Remove-Item Env:EXPIRO_OCR_ENGINE -ErrorAction SilentlyContinue
```

### 6. Train and serve YOLOv8 date-panel detection - XL

**Goal:** Replace full-frame OCR localization with an evaluated date-panel detector while keeping the current heuristic as a fallback.

**Files touched:** new training code outside the request-serving module, versioned external model storage, `backend/service/pipeline/regions.py`, `backend/service/tests/test_regions.py`, deployment configuration, `docs/STATE.md`.

**Dataset/training approach:** Train on `date_panels` from the SKU-disjoint manifest. Use a single date-panel class initially; retain EXP/MFG/LOT/MIXED labels for error analysis. Resize/letterbox to 640x640 RGB, evaluate mAP and recall on held-out SKUs, export the selected weights to ONNX, and version the model checksum with the experiment manifest hash.

**Serving contract:** `YoloRegionDetector` must load `backend/service/models/date_region_yolov8.onnx`, take 640x640 RGB input, and parse `[N,6]` rows (`x1,y1,x2,y2,objectness,class_id`). It must return the same `RegionDetection` contract as `HeuristicRegionDetector`; no code outside `backend/service/pipeline/regions.py` should change. The FastAPI HTTP request/response fields in `openapi.yaml` stay unchanged.

**Acceptance criteria:** A held-out SKU detector recall target is agreed before training; YOLO outperforms or equals heuristic ROI recall; missing/low-confidence regions fall back safely; the service reports `YoloRegionDetector` in metadata; model loading is bounded and observable.

**Verification:**

```powershell
Push-Location backend/service
$env:EXPIRO_OCR_ENGINE = 'fake'
.\.venv\Scripts\python.exe -m unittest tests.test_regions tests.test_api -v
Pop-Location
Remove-Item Env:EXPIRO_OCR_ENGINE -ErrorAction SilentlyContinue
```

### 7. Validate PaddleOCR handoff and date semantics - M

**Goal:** Measure targeted PaddleOCR token evidence against Flutter's `DateValidationEngine` without duplicating expiry policy on the server.

**Files touched:** `backend/service/pipeline/ocr.py`, `backend/service/pipeline/recognition.py`, `backend/service/tools/evaluate.py`, Flutter recognition/validation tests only if contract defects are found.

**Acceptance criteria:** Run real `PaddleOcrEngine` on labelled crops; record per-token text/confidence/box, model source/version, first-load behavior, and typed failure codes. Flutter must continue validating returned `raw_text` locally. Produce EXP-vs-MFG/BATCH/LOT confusion analysis from the same sample IDs.

**Verification:**

```powershell
Push-Location backend/service
$env:EXPIRO_OCR_ENGINE = 'fake'
.\.venv\Scripts\python.exe -m unittest discover -s tests -v
Remove-Item Env:EXPIRO_OCR_ENGINE -ErrorAction SilentlyContinue
.\.venv\Scripts\python.exe tools\run_pipeline.py --input ..\..\data\manifests\expiro-v1.json --photos-root ..\..\data\photos --output ..\..\results\paddle-smoke.jsonl --condition enhanced_fused --ocr-engine paddle
Pop-Location
flutter test test/features/recognition test/features/validation
```

### 8. Decide on optional Real-ESRGAN or Restormer escalation - L

**Goal:** Add expensive restoration only if real data shows classical enhancement cannot recover the difficult slices.

**Files touched:** a new explicit model adapter/policy under `backend/service/pipeline/`, its tests, external model storage, and evaluation reports.

**Acceptance criteria:** Define a confidence/quality trigger, bounded CPU/GPU memory and concurrency, timeout/fallback behavior, model checksum, p50/p95 latency, and date-level improvement on fade/glare slices. Keep the classical result whenever enhancement fails or does not justify its cost.

**Verification:** Run the three conditions from item 3 plus an escalation condition, then compare date exact match and p95 latency by SKU and degradation class.

### 9. Harden and deploy the service - L

**Goal:** Make `backend/service` safe to use from a physical phone and station instead of only a local workstation.

**Files touched:** deployment/container configuration, service configuration/auth modules, `backend/service/app/main.py`, API tests, privacy/retention documentation, and `docs/STATE.md`.

**Acceptance criteria:** Add PaddleOCR singleton caching (~50s/burst synthetic observation must be profiled and reduced), request size/time/concurrency limits, authenticated station/mobile access, CORS policy, health/model-version readiness, structured request IDs, persistent feedback storage, image retention/deletion policy, prewarmed model cache, and a staging URL. Profile the actual endpoint under burst load before pointing a phone demo at it.

**Verification:**

```powershell
Push-Location backend/service
$env:EXPIRO_OCR_ENGINE = 'fake'
.\.venv\Scripts\python.exe -m unittest discover -s tests -v
Pop-Location
Remove-Item Env:EXPIRO_OCR_ENGINE -ErrorAction SilentlyContinue

Push-Location backend/service
.\.venv\Scripts\python.exe -m uvicorn app.main:app --host 0.0.0.0 --port 8000
Pop-Location
```

Then run the real-phone cloud escalation step in `docs/DEVICE-SMOKE-TEST.md` against the staging or USB `adb reverse` (`http://127.0.0.1:8000`) service.

## Product and platform hardening

### 10. Complete reboot-safe notifications - S

**Goal:** Prove or disprove scheduled reminder survival through a physical Android reboot.

**Files touched:** `docs/MANUAL-TEST-PLAN.md`, `docs/STATE.md`, Android manifest only if the test finds a package requirement.

**Acceptance criteria:** Complete every PASS/FAIL field, preserve relevant `dumpsys alarm`/Logcat evidence, and state the real device result.

**Verification:** Follow `docs/MANUAL-TEST-PLAN.md` on a physical phone.

### 11. Provision Firebase services - M

**Goal:** Replace development-only Firebase fakes with a non-production project while retaining fakes for tests/offline work.

**Files touched:** untracked Firebase configuration, focused adapter tests, `docs/STATE.md`; never commit Firebase JSON, signing keys, service accounts, or real Dart define values.

**Acceptance criteria:** Device-tested email, anonymous, Google sign-in, FCM token, and explicit Firestore conflict policy; disabled Firebase still selects working fakes.

**Verification:**

```powershell
flutter test test/features/auth test/features/inventory
flutter run --flavor staging --dart-define=FLAVOR=staging --dart-define=API_BASE_URL=https://<staging-host> --dart-define=ENABLE_FIREBASE=true
```

### 12. Build and validate the ESP32-S3 station - L

**Goal:** Turn the source-reviewed skeleton into a tested optics/camera/upload station.

**Files touched:** `firmware/esp32_scan_station/`, board pin configuration, firmware README, service station endpoint tests, `docs/STATE.md`.

**Acceptance criteria:** ESP-IDF builds/flashes the actual board; OV5640 autofocus and LED PWM work safely; provisioning persists credentials; a JPEG reaches both mock and real service; paired polarization evidence follows `docs/DATA-COLLECTION.md`.

**Verification:**

```bash
cd firmware/esp32_scan_station
idf.py set-target esp32s3
idf.py build flash monitor
```

### 13. Confirm CI and decide modernization - M / XL

**Goal:** Observe a real GitHub Actions run, then defer or approve the ADR 0016 modernization only when its criteria are met.

**Files touched:** `.github/workflows/ci.yaml`, `docs/ENVIRONMENT.md`, `docs/ADR/0016-flutter-upgrade-decision.md`, and all required migration code only after approval.

**Acceptance criteria:** CI reports a real format/analyze/test/mock/service/APK result. Any Riverpod/Drift/go_router upgrade follows ADR 0016's go/no-go and rollback plan; it is not bundled with recognition research work.

**Verification:**

```powershell
dart format .
flutter analyze
flutter test

Push-Location backend/mock
.\.venv\Scripts\python.exe -m unittest discover -s tests -v
Pop-Location

Push-Location backend/service
$env:EXPIRO_OCR_ENGINE = 'fake'
.\.venv\Scripts\python.exe -m unittest discover -s tests -v
Pop-Location
Remove-Item Env:EXPIRO_OCR_ENGINE -ErrorAction SilentlyContinue

backend\service\.venv\Scripts\python.exe -m unittest discover -s dataset\tests -v
```