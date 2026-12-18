# Backlog

## Phase 1
- [x] Establish application structure, configuration, routing, theming, and dependency injection.

## Phase 2
- [x] Implement immutable validation domain types, Result/Failure primitives, and the DateValidationEngine test suite.

## Phase 3
- [x] Implement Drift local persistence, Dio transport policies, Firebase adapters, repository contracts, and data-layer tests.

## Phase 4
- [x] Implement camera burst capture, ML Kit fast path, FastAPI gateway, and confidence-aware dual-path recognition.

## Phase 5
- [x] Implement auth, inventory, reminders, station, feedback, settings, accessibility, and working feature UI.

## Remaining phases
- [x] Add backend mock, API contract, and ESP32 skeleton.
- [x] Complete test coverage, CI, and project documentation.

## Open items (2026-12-18)
- [ ] **PaddleOCR singleton caching (~50s/burst):** Cache a single `PaddleOcrEngine` instance across pipeline construction (`backend/service/app/factory.py`, `backend/service/app/main.py`), add warmup and bounded concurrency, and profile real-product burst latency (the only synthetic local run took ~50.5s/burst).
- [ ] **Camera analyzer throttle (~5fps) for GC churn:** Throttle live frame sampling in `MultiFrameCameraCaptureController._onCameraImage` (`lib/features/scanner/presentation/multi_frame_camera_capture_controller.dart`) to ~5fps to reduce continuous allocation and GC churn on physical Android devices.
- [ ] **Android predictive back (`android:enableOnBackInvokedCallback`):** Configure `android:enableOnBackInvokedCallback` in `android/app/src/main/AndroidManifest.xml` and verify Android 13+ back navigation on hardware.
- [ ] **Camera HAL 1280x720 three-use-case stream config:** Validate and harden `ResolutionPreset.high` (1280x720) simultaneous preview + `startImageStream` + `takePicture` (`lib/features/scanner/presentation/multi_frame_camera_capture_controller.dart`) on physical Android CameraX HAL devices (`UNVERIFIED`).
- [ ] **Physical-device smoke test & reboot-safe notifications:** Complete `docs/DEVICE-SMOKE-TEST.md` over USB `adb reverse tcp:8000 tcp:8000` (`API_BASE_URL=http://127.0.0.1:8000`) and `docs/MANUAL-TEST-PLAN.md` on real Android hardware (`UNVERIFIED`).
- [ ] **Real product dataset & classical-pipeline benchmark:** Collect SKU-held-out packaging images/labels (`docs/DATA-COLLECTION.md`) and benchmark `baseline`, `enhanced`, and `enhanced_fused` (`docs/EVALUATION.md`) before training `YoloRegionDetector` (`UNVERIFIED`).
