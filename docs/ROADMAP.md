# Expiro Delivery Roadmap

This is the dependency-ordered work remaining after the Phase 8 stabilization pass. Sizes are effort estimates for one developer: **S** ≤2 days, **M** 3–5 days, **L** 1–2 weeks, **XL** >2 weeks. Start every item from the verified baseline in `docs/ENVIRONMENT.md` and keep `docs/STATE.md` current when evidence changes.

## 1. Establish a real Android baseline — S

**Goal:** Turn the existing APK build into a documented device run before changing architecture or CV code.

**Files touched:** `docs/STATE.md`, `docs/BACKLOG.md` if defects appear, and focused tests only when a reproduced failure needs a fix.

**Acceptance criteria:** A physical Android device records successful app launch, camera permission, camera preview, a seven-frame capture attempt, ML Kit invocation, TTS/haptic behavior, and the result of the service-level integration test on an Android target. Record device model, Android version, and any blocked capability.

**Verification:**

```powershell
flutter devices
flutter run --flavor dev --dart-define=FLAVOR=dev --dart-define=API_BASE_URL=http://<LAN-IP>:8000 --dart-define=ENABLE_FIREBASE=false
flutter test integration_test/scan_flow_test.dart
```

Do not call an emulator-only UI boot a camera or ML Kit validation.

## 2. Complete reboot-safe notification validation — S

**Goal:** Prove, or accurately disprove, reminder survival through a real Android reboot.

**Files touched:** `docs/MANUAL-TEST-PLAN.md`, `docs/STATE.md`, `android/app/src/main/AndroidManifest.xml` only if the physical test exposes a package-required declaration change.

**Acceptance criteria:** Complete every pass/fail field in the manual plan: schedule, leave app closed, reboot, observe delivery, verify one persistent local reminder, and verify stop/delete behavior after a follow-up reboot.

**Verification:** Follow the exact `adb` procedure in `docs/MANUAL-TEST-PLAN.md`; preserve relevant `dumpsys alarm` and Logcat evidence with the result.

## 3. Provision real Firebase services — M

**Goal:** Replace development-only Firebase fakes with a non-production Firebase project while retaining the fakes for offline tests.

**Files touched:** untracked local Firebase configuration only, `README.md`, `docs/STATE.md`, and tests for any discovered adapter API mismatch. Do not commit `google-services.json`, `GoogleService-Info.plist`, or Dart define values.

**Acceptance criteria:** Email/password, anonymous, and Google sign-in work on a device; the app receives an FCM token; Firestore inventory sync has an explicitly tested conflict policy; disabled Firebase still selects the working fakes.

**Verification:**

```powershell
flutter run --flavor staging --dart-define=FLAVOR=staging --dart-define=API_BASE_URL=https://<staging-host> --dart-define=ENABLE_FIREBASE=true
flutter test test/features/auth test/features/inventory
```

The resolved `google_sign_in` is v6.3.0. Do not use v7 API examples until the ADR 0016 migration branch is approved.

# Real Recognition Backend — the research contribution

Everything under this section is **not implemented**. `backend/mock` only returns fixtures with a `mock:` processing path. The end state must preserve the request/response contract in `openapi.yaml`: accept a barcode, five to ten base64 JPEG frames, and an optional packaging template; return `barcode`, `raw_text`, calibrated `confidence`, `regions` with normalized bounds, and a truthful `processing_path`. Flutter must continue to pass returned OCR text through `DateValidationEngine`.

## 4. Build the labelled dataset and reproducible experiment registry — L

**Goal:** Create the data needed for detector training and fair baseline/enhancement/polarization comparison.

**Files touched:** new `backend/data/README.md`, `backend/data/manifests/`, `backend/tools/validate_dataset.py`, `backend/tools/split_dataset.py`, `docs/EVALUATION.md`, and a versioned, access-controlled external image store rather than Git.

**Acceptance criteria:** Each sample has product/template ID, expiry ground truth, EXP/MFG/BATCH labels, date-panel bounding box, degradation tags (fade/glare/blur/curve), capture metadata, consent/retention status, and paired unpolarized/cross-polarized burst ID where applicable. Train/validation/test splits are product-disjoint so the template lookup cannot leak a product into test metrics.

**Verification:**

```powershell
python backend/tools/validate_dataset.py --manifest backend/data/manifests/v1.jsonl
python backend/tools/split_dataset.py --check-product-disjoint backend/data/manifests/v1.jsonl
```

Report the baseline, enhanced, and enhanced-plus-polarized conditions using the CER, date exact-match, and EXP-vs-MFG precision/recall protocol in `docs/EVALUATION.md`.

## 5. Train and serve YOLOv8 expiry-region detection — L

**Goal:** Detect date panels before OCR instead of passing whole images to text recognition.

**Files touched:** new `backend/training/region_detector/`, `backend/models/README.md`, `backend/app/recognition/region_detector.py`, `backend/app/main.py`, `backend/tests/test_region_detector.py`, `openapi.yaml` only if a backward-compatible region field addition is needed.

**Acceptance criteria:** Train on the labelled date-panel boxes, report class-wise precision/recall and mAP on a held-out product set, export the selected YOLOv8 model to ONNX, load it once at FastAPI startup, and return one or more `OcrRegion` entries as `[left, top, width, height]` normalized to each source image. Include a detector confidence threshold and no-region failure path.

**Verification:**

```powershell
python -m backend.training.region_detector.train --config backend/training/region_detector/config.yaml
python -m backend.training.region_detector.export_onnx --weights <best-weights> --output backend/models/region_detector.onnx
python -m unittest backend/tests/test_region_detector.py -v
python -m unittest discover -s backend/tests -v
```

The serving output must satisfy the existing `ExpiryRecognitionResponse` schema and the mock contract tests must be extended to assert non-fixture processing paths.

## 6. Implement and tune OpenCV preprocessing — L

**Goal:** Improve detector crops before OCR with a measured, reproducible image chain.

**Files touched:** new `backend/app/recognition/preprocessing.py`, `backend/app/recognition/preprocessing_config.py`, `backend/tests/test_preprocessing.py`, `backend/experiments/preprocessing/`, `docs/EVALUATION.md`.

**Acceptance criteria:** Implement parameterized denoising, CLAHE contrast enhancement, perspective correction from crop geometry, adaptive thresholding, and sharpening. Preserve an unmodified crop and emit intermediate diagnostics only in controlled experiment storage. Tune parameters by degradation slice on validation data, freeze the selected configuration, and report the quality/latency trade-off rather than selecting settings from test data.

**Verification:**

```powershell
python -m backend.experiments.preprocessing.sweep --config backend/experiments/preprocessing/sweep.yaml
python -m unittest backend/tests/test_preprocessing.py -v
```

Acceptance requires an improvement over whole-image baseline OCR on validation data without a regression on clean labels or an unbounded per-frame latency increase.

## 7. Implement deterministic multi-frame fusion — L

**Goal:** Fuse evidence from the five-to-ten-frame burst so characters visible in only a subset can be recovered.

**Files touched:** new `backend/app/recognition/frame_alignment.py`, `backend/app/recognition/frame_fusion.py`, `backend/tests/test_frame_fusion.py`, and `backend/app/recognition/pipeline.py`.

**Acceptance criteria:** Select usable frames by focus/glare/region confidence, align detector crops to a reference, produce a fused crop or character-evidence lattice, preserve frame provenance, and degrade safely to the strongest single crop when alignment confidence is low. The algorithm must be deterministic for a fixed input and configuration.

**Verification:**

```powershell
python -m unittest backend/tests/test_frame_fusion.py -v
python -m backend.experiments.evaluate --condition enhanced --manifest backend/data/manifests/v1.jsonl
```

Compare five-frame, ten-frame, and best-single-frame performance and latency. Do not count duplicated near-identical frames as independent evidence.

## 8. Integrate PaddleOCR and the validation handoff — L

**Goal:** Generate OCR text and uncertainty from target regions, then rely on Flutter's pure-Dart engine for expiry selection and confirmation policy.

**Files touched:** new `backend/app/recognition/paddle_ocr_engine.py`, `backend/app/recognition/pipeline.py`, `backend/tests/test_ocr_contract.py`, `backend/app/main.py`, and `backend/mock` fixtures/tests when the real response replaces them.

**Acceptance criteria:** PaddleOCR receives processed targeted crops, returns line/text confidence and region provenance, and the API concatenates only relevant evidence into `raw_text`. The backend calibrated confidence must be in `[0,1]`; Flutter still invokes `DateValidationEngine` and never trusts a bare backend date. Validate EXP/MFG/BATCH disambiguation against labelled data and emit a truthful `processing_path` such as `yolov8-region+opencv+paddleocr+frame-fusion`.

**Verification:**

```powershell
python -m unittest backend/tests/test_ocr_contract.py -v
python -m unittest discover -s backend/tests -v
flutter test test/features/recognition test/features/validation
```

Report CER, date-level exact match, and EXP-vs-MFG precision/recall by degradation class. Contract tests must exercise five, ten, and invalid-frame requests from `openapi.yaml`.

## 9. Add optional Real-ESRGAN or Restormer escalation — M

**Goal:** Apply expensive enhancement only when detector/OCR evidence shows it is worth the latency.

**Files touched:** new `backend/app/recognition/enhancement.py`, `backend/app/recognition/escalation_policy.py`, model manifests under `backend/models/`, `backend/tests/test_enhancement_policy.py`, and experiment reports.

**Acceptance criteria:** The default pipeline works without a super-resolution/restoration model. Escalate only for defined low-quality, low-confidence crops; cap memory and request concurrency; record model/version/latency in `processing_path` or structured logs. Keep the original/preprocessed fallback when enhancement fails.

**Verification:**

```powershell
python -m unittest backend/tests/test_enhancement_policy.py -v
python -m backend.experiments.evaluate --compare-enhancement --manifest backend/data/manifests/v1.jsonl
```

Adopt a model only if the difficult glare/fade slices improve date exact match enough to justify measured p95 latency and hardware cost. A cosmetic sharper image is not sufficient.

## 10. Replace the mock only after contract and evaluation gates pass — M

**Goal:** Make `backend/mock` an explicit development fallback and deploy a separately versioned real FastAPI service.

**Files touched:** new `backend/app/main.py`, `backend/tests/`, `backend/requirements.txt`, `openapi.yaml`, `docs/API_CONTRACT.md`, Flutter gateway tests, deployment configuration outside this repository if it contains secrets.

**Acceptance criteria:** The real service validates input sizes/frame count, authenticates production callers, reports health/model versions, has bounded timeouts, and matches `openapi.yaml`. The mobile app can target it without gateway code changes. Fixtures remain available for offline developer tests.

**Verification:**

```powershell
python -m unittest discover -s backend/tests -v
cd backend/mock && python -m unittest discover -s tests -v
flutter test test/features/recognition
```

Run a staging device scan against the real API and attach the experiment report before changing the default endpoint.

# Platform and product hardening

## 11. Build and validate the ESP32-S3 station — L

**Goal:** Convert the source-verified firmware skeleton into a real, safe scan station.

**Files touched:** `firmware/esp32_scan_station/main/main.c`, `firmware/esp32_scan_station/sdkconfig.defaults`, board-specific pin configuration, `firmware/esp32_scan_station/README.md`, `docs/STATE.md`, and firmware tests if an ESP-IDF test harness is introduced.

**Acceptance criteria:** ESP-IDF 5.x builds for the actual board; OV5640 camera initializes; `esp_camera_af_is_supported`, init, trigger, and wait succeed on the actual module; PWM safely drives the external LED circuit; provisioning stores credentials; a JPEG POST reaches the mock and then the real service; cross-polarizer geometry is photographed and recorded.

**Verification:**

```bash
cd firmware/esp32_scan_station
idf.py set-target esp32s3
idf.py menuconfig
idf.py build flash monitor
```

Then run the existing mock contract test and inspect station snapshot results from the mobile app. Never use unset generic GPIO defaults on a physical board.

## 12. Make CI evidence-based — S

**Goal:** Confirm the workflow uses the known Flutter baseline and produces an observable GitHub Actions result.

**Files touched:** `.github/workflows/ci.yaml`, `docs/STATE.md`, `docs/ENVIRONMENT.md` only if the hosted runner proves a different constraint.

**Acceptance criteria:** The workflow uses Flutter 3.38.4/Dart 3.10.3 or a deliberately reviewed successor, runs format/analyze/tests/mock tests/dev APK, and reports whether the emulator integration job actually starts. Do not infer success from YAML alone.

**Verification:**

```powershell
git push
# Inspect the resulting GitHub Actions run and preserve the job URLs/results in the handover record.
```

## 13. Decide on the Flutter modernization branch — XL

**Goal:** Execute ADR 0016 only after hardware and backend milestones leave enough regression capacity.

**Files touched:** `pubspec.yaml`, `pubspec.lock`, `android/`, `lib/core/di/`, `lib/core/router/`, `lib/core/database/`, affected feature providers/adapters/tests, CI, ADRs, and environment documentation.

**Acceptance criteria:** Satisfy every go criterion in ADR 0016, migrate Riverpod/routing/Drift together, retain a data-preserving migration test, produce all flavor APKs, and complete device smoke tests. Roll back as described in the ADR if any solver or device gate fails.

**Verification:**

```powershell
dart format .
flutter analyze
flutter test
flutter build apk --debug --flavor dev --dart-define=FLAVOR=dev --dart-define=API_BASE_URL=http://10.0.2.2:8000 --dart-define=ENABLE_FIREBASE=false
```

Do not start this work in the final four weeks before a capstone delivery or while the recognition API contract is unstable.