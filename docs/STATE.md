# Expiro Current State

**Snapshot date:** 2026-07-31. This is a code-and-local-validation report, not a production-readiness claim. The authoritative build environment is `docs/ENVIRONMENT.md`.

## Verified in this stabilization pass

| Area | Evidence | Status |
| --- | --- | --- |
| Android compilation | Final validation ran `flutter build apk --debug --flavor dev` and produced `build/app/outputs/flutter-apk/app-dev-debug.apk` (246,572,929 bytes). | Verified build only |
| Static quality | `dart format .` reported 254 files with no changes; `flutter analyze` reported no issues. | Verified |
| Flutter tests | `flutter test` completed 128 tests successfully, including the raw-SQL schema contract and v1-to-v2 migration tests. | Verified |
| Mock contract | `python -m unittest discover -s tests -v` from `backend/mock` completed 2 tests successfully. | Verified |
| Reminder manifest | `AndroidManifest.xml` contains `RECEIVE_BOOT_COMPLETED`, `ScheduledNotificationReceiver`, and `ScheduledNotificationBootReceiver`, matching the resolved notifications package README. | Source-reviewed only |
| ESP32 autofocus symbols | Official `espressif/esp32-camera` v2.1.6 source declares the APIs used by `firmware/esp32_scan_station/main/main.c`; the component is exact-pinned to `2.1.6`. | Source-reviewed only |

## Feature modules

The status terms are deliberate: **Implemented** means a real code-path implementation exists; **Fake adapter** means the current runnable development behavior depends on a named fake or fixture; **Not started** means no implementation exists. No feature module is currently Not started, but several production integrations are not real or not hardware-tested.

| Module | Status | Real implementation file(s) | Current limitation |
| --- | --- | --- | --- |
| Auth | Fake adapter | `lib/features/auth/data/gateways/firebase_authentication_gateway.dart` | Dev selects `FakeAuthenticationGateway` while Firebase is disabled; Firebase, Google Sign-In, and anonymous sign-in have not been configured or device-tested. |
| Scanner | Implemented | `lib/features/scanner/presentation/multi_frame_camera_capture_controller.dart` | Camera burst and guidance code exists, but no Android device has opened the camera in this project. |
| Recognition | Fake adapter | `lib/features/recognition/data/services/dual_path_expiry_recognition_service.dart`, `lib/features/recognition/data/gateways/google_mlkit_on_device_recognition_gateway.dart`, `lib/features/recognition/data/gateways/fastapi_cloud_recognition_gateway.dart` | The active template repository is fake and the cloud endpoint is a deterministic FastAPI fixture; ML Kit has never run on hardware. |
| Validation | Implemented | `lib/features/validation/domain/date_validation_engine.dart` | Pure-Dart parsing, correction, disambiguation, and confidence logic is covered by automated tests; it has not yet been evaluated against the planned research dataset. |
| Inventory | Implemented | `lib/features/inventory/data/repositories/drift_inventory_repository.dart` | Local Drift-backed storage is tested. Firestore synchronization is optional, uses a fake in dev, and is not configured. |
| Reminders | Implemented | `lib/features/reminders/data/services/local_notification_scheduler.dart` | Scheduling code and Android receiver declarations exist, but notification delivery through a reboot has never been tested. |
| IoT | Fake adapter | `lib/features/iot/data/services/station_coordinator.dart`, `lib/features/iot/data/gateways/fastapi_station_live_feed_gateway.dart` | Station polling can use the mock and falls back to a fake; no ESP32 has been compiled, flashed, paired, or observed. |
| Feedback | Fake adapter | `lib/features/feedback/data/services/feedback_queue_service.dart`, `lib/features/feedback/data/gateways/fastapi_feedback_upload_gateway.dart` | Local anonymized queue is tested; uploads terminate at a mock fixture rather than a real retention/auth service. |
| Settings | Implemented | `lib/features/settings/data/repositories/drift_settings_repository.dart` | Local settings and export logic are tested; export destination/sharing is not implemented. |
| Accessibility | Implemented | `lib/features/accessibility/data/services/flutter_accessibility_service.dart` | TTS and haptics are implemented behind an interface but have not been tried on hardware. |

## Written but not executed on target hardware

- The debug APK was built, but it was **not installed or launched** on an Android device in this pass.
- `integration_test/scan_flow_test.dart` has **never executed on an Android emulator or device**. It exercises service-level fakes and does not prove camera, ML Kit, or notifications.
- The camera plugin and Google ML Kit barcode/text recognition have **never run on hardware** for this repository.
- Reboot-safe notifications have **not** been tested. Follow `docs/MANUAL-TEST-PLAN.md`; source declarations are not evidence of reboot delivery.
- The ESP32-S3 station has **never been compiled, flashed, provisioned, or focused**. ESP-IDF was not installed on the verification machine.
- No Firebase project, native Firebase configuration, Firestore synchronization, FCM registration, email login, Google Sign-In, or anonymous Firebase login has been verified.
- The iOS project has **not** been built or tested; this stabilization pass ran on Windows.
- GitHub Actions has not been observed running from this pass. Its workflow configuration is code-reviewed only.
- **No real CV models exist.** There is no trained YOLOv8 detector, OpenCV production pipeline, Real-ESRGAN/Restormer model, multi-frame model, or PaddleOCR service. `backend/mock` returns fixtures.

## Named fake boundaries

| Fake | Runtime role today | Replace or retain it by |
| --- | --- | --- |
| `lib/core/firebase/fake_firebase_bootstrap.dart` | Active when `ENABLE_FIREBASE=false`; permits offline development. | Configure a Firebase project and enable `FirebaseCoreBootstrap`; retain the fake for dev/tests. |
| `lib/core/push/fake_push_token_gateway.dart` | Active when Firebase is disabled. | Configure and device-test FCM; retain for offline/test scopes. |
| `lib/core/network/fake_network_connectivity.dart` | Test-only controllable connectivity. | Retain; production uses `ConnectivityPlusNetworkConnectivity`. |
| `lib/features/auth/data/gateways/fake_authentication_gateway.dart` | Active dev identity implementation. | Configure Firebase Auth and Google OAuth/SHA fingerprints; retain for local testing. |
| `lib/features/inventory/data/sync/fake_inventory_sync_gateway.dart` | Active when Firebase is disabled. | Configure and test `FirestoreInventorySyncGateway`; retain as offline fallback. |
| `lib/features/recognition/data/gateways/fake_packaging_template_repository.dart` | Active runtime barcode context source. | Build a real catalog/template API with versioned templates and historical corrections. |
| `lib/features/recognition/data/gateways/fake_on_device_recognition_gateway.dart` | Test-only recognition double. | Retain; production provider already constructs the ML Kit gateway. |
| `lib/features/recognition/data/gateways/fake_cloud_recognition_gateway.dart` | Test-only cloud double. | Retain; production provider already calls the FastAPI adapter, which still reaches a mock service. |
| `lib/features/reminders/data/services/fake_notification_scheduler.dart` | Test-only scheduler. | Retain; production provider already constructs the local notifications scheduler. |
| `lib/features/iot/data/gateways/fake_station_live_feed_gateway.dart` | Runtime fallback when the station API fails. | Replace the fixture behavior with real station/backend health after hardware and backend exist; keep a deliberate offline fallback. |
| `lib/features/accessibility/data/services/fake_accessibility_service.dart` | Test-only accessibility double. | Retain; production provider constructs `FlutterAccessibilityService`. |

## Known risks

| Severity | Risk | Why it matters / next control |
| --- | --- | --- |
| Critical | Recognition backend is entirely fixture-based. | The capstone's research claim has no measured model accuracy yet. Implement and evaluate the backend sequence in `docs/ROADMAP.md`. |
| High | No mobile hardware validation. | Camera, ML Kit, permissions, TTS, haptics, and notifications can fail despite passing Dart tests. Run physical-device smoke tests before demos. |
| High | No real ESP32 validation. | Camera pins, autofocus, provisioning, LED PWM, network upload, and optical assembly are unproven. Build/flash a representative station. |
| High | Firebase production services are unconfigured. | Auth, sync, and push are unproven and development uses fakes. Provision a non-production Firebase project before claiming those features work. |
| Medium | CI had a historical Flutter 3.27.4 pin while the project requires Dart 3.10.3. | This handover aligns the workflow configuration to the verified Flutter 3.38.4 baseline, but no GitHub Actions run has confirmed it yet. |
| Medium | `flutter_timezone` 5.1.0 brings legacy AGP artifacts. | It previously required online Gradle resolution and contributes build-cache risk; preserve the known `gradle.properties` settings and review via ADR 0016. |
| Medium | Raw-SQL Drift schema is manually maintained. | Schema and v1 migration tests now guard it, but every table change must update both code and contract test. |
| Medium | Notification reboot behavior is unverified. | Receiver declarations are present; execute the documented physical-device reboot test. |
| Medium | iOS compatibility is unverified. | The project tree exists but has no macOS/Xcode validation baseline. |