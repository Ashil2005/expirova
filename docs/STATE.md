# Expiro Current State

**Snapshot date:** 2026-12-18 (maintenance update after drive move `A:` -> `D:` and Antigravity switch). This is a code-and-local-validation report, not a production-readiness claim. `docs/ENVIRONMENT.md` remains the authoritative Android build baseline. Anything not proven on a physical device or real product data is **UNVERIFIED**.

## Environment

- **Repository root:** `D:\fluter\Expriova` (renamed from `A:`; folder typo is intentional — never rename).
- **Toolchain (on `C:`):** Flutter 3.38.4 stable (directory misnamed `flutter_windows_3.27.4-stable`), Dart 3.10.3, Eclipse Temurin JDK 17.0.15+6, Gradle 8.14, AGP 8.11.1, Kotlin 2.2.20, Android SDK 35.0.1 (`android-36`, build-tools 35.0.1), NDK 28.2.13676358, Python 3.12.10 (`backend/mock/.venv` and `backend/service/.venv`).
- **Physical-device networking:** USB `adb reverse tcp:8000 tcp:8000` (re-run after every USB replug) with `API_BASE_URL=http://127.0.0.1:8000`. LAN IP + firewall does not work on this workstation; `10.0.2.2` is Android emulator-only.
- **Port 8000 rule:** Run **at most one** backend (`backend/mock` or `backend/service`) on port 8000.

## Verified locally

| Area | Evidence | Status |
| --- | --- | --- |
| Flutter quality | On 2026-12-18 after `flutter clean` and `flutter pub get`: `dart format .` reported 276 files (0 changed), `flutter analyze` reported no issues, and `flutter test` passed 131 tests. | Verified on 2026-12-18. |
| Offline mock | `backend/mock` contract tests passed (2 tests) via `backend/mock/.venv\Scripts\python.exe`. | Verified on 2026-12-18. |
| Real recognition service (CI boundary) | `backend/service` passed 24 unit/API tests with `EXPIRO_OCR_ENGINE=fake` (env var cleared immediately after). | Verified on 2026-12-18 (fake OCR boundary only). |
| Real recognition service (PaddleOCR) | On 2026-07-31, a cached PaddleOCR 3.7.0 / PaddlePaddle 3.3.1 run recovered `EXP 31/08/2027` from a synthetic five-frame JPEG burst (~50.5s total). Not re-run after drive move. | **UNVERIFIED** on real product packaging, deployment, or post-move rerun. |
| Dataset tooling | JSON Schema/example, SKU-disjoint manifest builder, and offline labelling helper passed 3 tests via `backend/service/.venv\Scripts\python.exe`. | Verified on 2026-12-18; no human dataset has been collected (**UNVERIFIED** on real photos). |
| Android build | On 2026-07-31 (pre-move), Phase 8/9 produced universal debug, arm64 debug (115.11 MiB), and unsigned arm64 release (41.50 MiB) APKs; exact commands and sizes are in `docs/ENVIRONMENT.md`. Not rebuilt during this docs/env-only pass. | **UNVERIFIED** post-drive-move rebuild; no APK install/launch verified in this repository. |
| API compatibility | `openapi.yaml` was intentionally unchanged. `FastApiCloudRecognitionGateway` reads only `raw_text`, `confidence`, and `barcode`, so the service's additive `processing_metadata` is ignored safely. | Source-reviewed and API-tested with the fake OCR boundary. |
| Reminder manifest | Android declares `RECEIVE_BOOT_COMPLETED`, `ScheduledNotificationReceiver`, and `ScheduledNotificationBootReceiver` for the resolved notifications package. `android:enableOnBackInvokedCallback` is not yet configured. | Source-reviewed only (**UNVERIFIED** on hardware). |
| ESP32 autofocus symbols | The exact-pinned `espressif/esp32-camera` v2.1.6 source declares the APIs used by the firmware skeleton. | Source-reviewed only (**UNVERIFIED** on hardware). |

The real PaddleOCR model files downloaded to the verification workstation's user cache (`C:\Users\ashil\.paddlex\official_models`), not to this repository. The adapter explicitly disables oneDNN/MKLDNN because the default Windows CPU path failed with `ConvertPirAttribute2RuntimeAttribute`; the verified `engine="paddle"`, `enable_mkldnn=False`, and `enable_cinn=False` configuration succeeds.

## Feature modules

**Implemented** means a non-empty production-shaped code path exists. **Fake adapter** means development behavior still depends on a named fake, fixture, or in-memory endpoint. Hardware validation is called out separately.

| Module | Status | Real implementation file(s) | Current limitation |
| --- | --- | --- | --- |
| Auth | Fake adapter | `lib/features/auth/data/gateways/firebase_authentication_gateway.dart` | Dev selects `FakeAuthenticationGateway` while Firebase is disabled. Firebase, Google Sign-In, and anonymous sign-in are not configured or device-tested. |
| Scanner | Implemented | `lib/features/scanner/presentation/multi_frame_camera_capture_controller.dart` | Camera burst and guidance code exist, but no Android device has opened the camera in this project. |
| Recognition | Implemented | `backend/service/pipeline/recognition.py`, `backend/service/pipeline/preprocess.py`, `backend/service/pipeline/fusion.py`, `backend/service/pipeline/regions.py`, `backend/service/pipeline/ocr.py` | The classical cloud path is real, but it has no product dataset evaluation, trained YOLO model, deployment/authentication, or hardware scan evidence. The mobile template repository remains fake. |
| Validation | Implemented | `lib/features/validation/domain/date_validation_engine.dart` | Automated parser/correction/disambiguation tests pass; no planned research dataset evaluation has occurred. |
| Inventory | Implemented | `lib/features/inventory/data/repositories/drift_inventory_repository.dart` | Local Drift storage is tested. Firestore sync is optional, fake in dev, and unconfigured. |
| Reminders | Implemented | `lib/features/reminders/data/services/local_notification_scheduler.dart` | Scheduling code and Android receivers exist, but reboot delivery has not been tested on a device. |
| IoT | Fake adapter | `lib/features/iot/data/services/station_coordinator.dart`, `backend/service/app/main.py` | The service can accept a station JPEG, but no ESP32 has been compiled, flashed, paired, or observed. |
| Feedback | Fake adapter | `lib/features/feedback/data/services/feedback_queue_service.dart`, `backend/service/app/main.py` | Local anonymized queue is tested; service acknowledgements are in memory and have no real retention, auth, or upload deployment. |
| Settings | Implemented | `lib/features/settings/data/repositories/drift_settings_repository.dart` | Local settings/export logic is tested; no system sharing/export destination is implemented. |
| Accessibility | Implemented | `lib/features/accessibility/data/services/flutter_accessibility_service.dart` | TTS and haptics are implemented behind an interface but have not been run on hardware. |

## Real recognition service today

`backend/service` is a separate FastAPI service; `backend/mock` remains an intentionally deterministic offline contract fixture. Select one only by changing the Flutter `API_BASE_URL`.

- Decodes base64 JPEGs, applies EXIF orientation, bilateral denoise, CLAHE, compact-specular glare suppression, document-edge perspective correction, unsharp masking, and an adaptive-threshold companion variant.
- Scores burst sharpness, drops weak frames, attempts ECC translation alignment, and median-fuses retained frames. Alignment failure safely keeps the source frame.
- Uses full-frame PaddleOCR token evidence to create padded heuristic date ROIs, then re-reads each ROI and joins focused evidence into `raw_text`.
- Uses actual PaddleOCR 3.x lazily on the service's default path. `FakeOcrEngine` is selected only with `EXPIRO_OCR_ENGINE=fake` for CI/interface tests. Model initialization/download/prediction failures return a typed `OcrError` and a non-crashing `NO_READ` response.
- Adds `processing_metadata` with stage timings, decoded/used/aligned frame counts, detector/engine name, region count, glare fraction, and typed error code when applicable.
- Has no trained Expiro detector: `YoloRegionDetector` is a deliberate `NotImplementedError` seam expecting `backend/service/models/date_region_yolov8.onnx`, 640x640 RGB input, and `[N, 6]` (`x1,y1,x2,y2,objectness,class_id`) output.

The only real end-to-end timing captured so far is a synthetic local five-frame test: approximately 20.4 seconds full-frame OCR plus 30.1 seconds focused OCR on the verification workstation. This is a diagnostic observation, **not** a latency benchmark or an acceptable production target.

## Written but not executed on target hardware (UNVERIFIED)

Everything below remains **UNVERIFIED** on physical devices or real product data:

- APK install and launch on an Android phone (and post-drive-move APK rebuild).
- `integration_test/scan_flow_test.dart` has **never** run on an emulator or device. It uses service-level fakes and cannot prove camera, ML Kit, or notifications.
- Camera (including Camera HAL 1280x720 / `ResolutionPreset.high` three-use-case stream config: preview + `startImageStream` + `takePicture`), ML Kit barcode/text recognition, notification reboot recovery, TTS, haptics, Firebase, Google Sign-In, and anonymous Firebase sign-in have not run on hardware.
- The real service has not been evaluated on real product packaging or hardware bursts; only a synthetic local image has exercised `PaddleOcrEngine`.
- The ESP32-S3 firmware has never been compiled, flashed, provisioned, focused, or connected to either backend.
- No trained YOLOv8 date-region model, Real-ESRGAN model, Restormer model, packaging-template catalog, authentication layer, persistent server database, or deployed CV service exists.
- iOS and GitHub Actions runs have not been observed from this repository.

## Named fakes and fixtures

| Boundary | Runtime role today | Replace or retain it by |
| --- | --- | --- |
| `backend/mock` | Deterministic contract fixture for offline mobile/firmware development. | Retain permanently as a development option; point production/staging URLs to a separately deployed `backend/service`. |
| `backend/service/pipeline/ocr.py:FakeOcrEngine` | Deterministic CI/test OCR selected only by `EXPIRO_OCR_ENGINE=fake`. | Retain for tests; use the default `PaddleOcrEngine` for experiments and deployments. |
| `lib/core/firebase/fake_firebase_bootstrap.dart` | Active with `ENABLE_FIREBASE=false`. | Configure a Firebase project and enable `FirebaseCoreBootstrap`; retain fake for dev/tests. |
| `lib/core/push/fake_push_token_gateway.dart` | Active with Firebase disabled. | Configure and device-test FCM; retain for offline/test scopes. |
| `lib/features/auth/data/gateways/fake_authentication_gateway.dart` | Active development identity implementation. | Configure Firebase Auth and Google OAuth/SHA fingerprints; retain for local testing. |
| `lib/features/inventory/data/sync/fake_inventory_sync_gateway.dart` | Active when Firebase is disabled. | Configure and test Firestore sync; retain as offline fallback. |
| `lib/features/recognition/data/gateways/fake_packaging_template_repository.dart` | Active barcode context source. | Build a versioned product/template catalog with correction history. |
| `lib/features/iot/data/gateways/fake_station_live_feed_gateway.dart` | Fallback if station API is unavailable. | Retain an explicit offline fallback after station hardware/service deployment. |
| `lib/features/recognition/data/gateways/fake_cloud_recognition_gateway.dart` | Test-only cloud recognition double. | Retain for tests; production gateway already understands the real service's unchanged fields. |

## Known risks

| Severity | Risk | Next control |
| --- | --- | --- |
| Critical | No labelled real-packaging dataset or accuracy experiment exists. | Follow `docs/DATA-COLLECTION.md`, build a SKU-held-out manifest, then run all three conditions and report `docs/EVALUATION.md` metrics. |
| High | The untrained heuristic/Paddle service is slow (~50s/burst on the only measured synthetic burst) and `create_recognition_pipeline()` lacks process-wide PaddleOCR singleton caching. | Implement PaddleOCR singleton caching/prewarm, cap request concurrency/timeouts, and profile real-product p50/p95 before a phone demo. |
| High | Unthrottled live camera analysis (`_onCameraImage` in `MultiFrameCameraCaptureController`) risks GC churn, and Camera HAL 1280x720 (`ResolutionPreset.high`) three-use-case stream config (preview + image stream + `takePicture`) is hardware-unverified. | Add a ~5fps analyzer throttle for GC churn and validate the 1280x720 three-use-case CameraX stream configuration on physical Android hardware. |
| High | No physical mobile or ESP32 validation exists. | Execute `docs/DEVICE-SMOKE-TEST.md` (over USB `adb reverse tcp:8000 tcp:8000`), `docs/MANUAL-TEST-PLAN.md`, and a station flash/upload test. |
| High | The real service has no deployment, persistence, authentication, rate limits, image-retention policy, or production observability. | Add a staging deployment only after dataset and latency gates pass. |
| High | No trained YOLO detector exists. | Collect/label date panels, train/export ONNX, then implement `YoloRegionDetector`. |
| Medium | `android:enableOnBackInvokedCallback` is not yet configured in `android/app/src/main/AndroidManifest.xml`. | Configure predictive back explicitly and verify back navigation on Android 13+. |
| Medium | PaddleOCR weights download lazily and the Windows CPU engine needs the verified non-oneDNN flags. | Prewarm/cache models in deployment and repeat verification on target OS/CPU. |
| Medium | Firebase production services remain unconfigured. | Provision a non-production project and run device acceptance tests. |
| Medium | Raw-SQL Drift schema is manually maintained. | Update raw SQL, schema guard, and migration test together for every table change. |
| Medium | Flutter/Riverpod/notification packages are intentionally behind current releases. | Follow the go/no-go rules in ADR 0016; do not upgrade ad hoc. |