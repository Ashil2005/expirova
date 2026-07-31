# Expiro

Expiro recovers expiry dates from difficult product packaging: faded ink, glare, blur, and curved print surfaces. It combines barcode-derived packaging context, 5-10 frame capture, targeted OCR, explainable pure-Dart validation, and a human confirmation loop for uncertain results.

## Components

- **Flutter mobile app:** Android-first consumer and inventory workflow, ready for iOS.
- **FastAPI contract mock:** realistic development responses while CV/ML binaries are unavailable.
- **ESP32-S3 station skeleton:** OV5640 autofocus, cross-polarized LED ring, Wi-Fi provisioning, and JPEG frame upload.

## What works today

The app has offline-first inventory, scanning UX, dual-path recognition routing, confidence-aware validation, reminders, feedback queues, station monitoring, accessibility controls, and settings. The mock server is runnable now; production YOLOv8, Real-ESRGAN/Restormer, multi-frame fusion, and PaddleOCR are intentionally represented by named `Fake*` adapters or deterministic mock fixtures until research models and data are available.

## Prerequisites

- Flutter `3.27.4` with Dart `3.10.3` or a compatible stable SDK.
- Android Studio / Android SDK and a Google Play emulator for camera, ML Kit, and integration tests.
- Python `3.12+` for the FastAPI mock.
- ESP-IDF `5.x` only when working on the scan station.

## First local run

1. Fetch Flutter dependencies:

   ```powershell
   flutter pub get
   ```

2. Start the mock backend in a separate terminal:

   ```powershell
   python -m venv backend/mock/.venv
   .\backend\mock\.venv\Scripts\Activate.ps1
   python -m pip install -r backend/mock/requirements.txt
   python -m uvicorn app.main:app --app-dir backend/mock --host 0.0.0.0 --port 8000 --reload
   ```

3. Run the Android development flavor. `10.0.2.2` reaches the host machine from the standard Android emulator:

   ```powershell
   flutter run --flavor dev --dart-define=FLAVOR=dev --dart-define=API_BASE_URL=http://10.0.2.2:8000 --dart-define=ENABLE_FIREBASE=false
   ```

For a physical device, replace `10.0.2.2` with the development machine's LAN IP. Open `http://127.0.0.1:8000/docs` to inspect the running mock contract.

## Flavors

| Flavor | Android application ID | Intended backend | Firebase default |
| --- | --- | --- | --- |
| `dev` | `com.expiro.expiro.dev` | local mock | disabled |
| `staging` | `com.expiro.expiro.staging` | shared staging API | opt in |
| `prod` | `com.expiro.expiro` | production API | opt in |

```powershell
# Development
flutter run --flavor dev --dart-define=FLAVOR=dev --dart-define=API_BASE_URL=http://10.0.2.2:8000 --dart-define=ENABLE_FIREBASE=false

# Staging
flutter run --flavor staging --dart-define=FLAVOR=staging --dart-define=API_BASE_URL=https://staging-api.example.org --dart-define=ENABLE_FIREBASE=true

# Production build
flutter build apk --release --flavor prod --dart-define=FLAVOR=prod --dart-define=API_BASE_URL=https://api.example.org --dart-define=ENABLE_FIREBASE=true
```

Never commit endpoint credentials, service-account JSON, signing keys, or Firebase values. Use shell environment variables, CI secrets, or a local launch configuration to supply them.

## Firebase setup

Firebase is optional in `dev`; Drift remains the local source of truth in every flavor. To enable the real adapters for Auth, Firestore sync, and FCM:

1. Create or select a Firebase project; enable Email/Password, Google Sign-In, Cloud Firestore, and Cloud Messaging.
2. Register Android apps for `com.expiro.expiro.dev`, `com.expiro.expiro.staging`, and `com.expiro.expiro`; register the iOS bundle IDs when iOS signing is established.
3. Run `firebase login`, then `dart pub global activate flutterfire_cli`, then `flutterfire configure` to create the platform app registrations. Add Android SHA-1/SHA-256 fingerprints before testing Google Sign-In.
4. Either configure the native default apps (`android/app/src/<flavor>/google-services.json` and `ios/Runner/GoogleService-Info.plist`) or pass all four values below. The Android Gradle plugin activates only when one of those JSON files exists. The bootstrap prefers a complete Dart-define set and otherwise uses the native default app.

   ```powershell
   flutter run --flavor staging --dart-define=FLAVOR=staging --dart-define=API_BASE_URL=https://staging-api.example.org --dart-define=ENABLE_FIREBASE=true --dart-define=FIREBASE_API_KEY=$env:FIREBASE_API_KEY --dart-define=FIREBASE_APP_ID=$env:FIREBASE_APP_ID --dart-define=FIREBASE_MESSAGING_SENDER_ID=$env:FIREBASE_MESSAGING_SENDER_ID --dart-define=FIREBASE_PROJECT_ID=$env:FIREBASE_PROJECT_ID
   ```

5. Configure Apple Push Notifications and the Android Google services plugin before validating FCM on devices. Keep all environment-specific configuration outside version control.

## Quality commands

```powershell
# Fast local checks
flutter analyze
flutter test

# Android instrumentation test; requires an Android emulator or device.
flutter test integration_test/scan_flow_test.dart

# Produce coverage data at coverage/lcov.info.
flutter test --coverage

# Mock API contract tests.
Push-Location backend/mock
python -m unittest discover -s tests -v
Pop-Location

# Development APK.
flutter build apk --debug --flavor dev --dart-define=FLAVOR=dev --dart-define=API_BASE_URL=http://10.0.2.2:8000 --dart-define=ENABLE_FIREBASE=false
```

`Makefile` wraps the common commands for developers with GNU Make. GitHub Actions performs format verification, analysis, tests, mock contract tests, an emulator-backed scan-flow test, and an Android APK build.

## Documentation

- `docs/ARCHITECTURE.md` — boundaries, dependency rules, and data flow.
- `docs/API_CONTRACT.md` and `openapi.yaml` — mobile, backend, and station contract.
- `docs/TEAM_GUIDE.md` — four-person ownership and 12-week delivery sequence.
- `docs/EVALUATION.md` — dataset protocol and experiment metrics.
- `docs/ADR/` — accepted architectural decisions.
- `firmware/esp32_scan_station/README.md` — station build, wiring, and optical assembly notes.

## Safety and privacy

The app does not auto-save a low-confidence expiry result. Confirmation evidence is queued without source imagery or identity and can be uploaded only through the feedback workflow. The mock server mirrors that policy by intentionally discarding image payloads after it returns its deterministic fixture.
