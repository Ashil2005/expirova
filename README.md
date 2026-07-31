# Expiro

Expiro is an offline-first, AI-assisted expiry-date recovery capstone for degraded product packaging. The mobile app captures a five-to-ten-frame burst, uses barcode-derived context, applies confidence-aware pure-Dart validation, and requires human confirmation when evidence is weak.

## What works today

- **Verified build:** the Android `devDebug` APK was built on 2026-07-31 at `build/app/outputs/flutter-apk/app-dev-debug.apk` (246,572,929 bytes at build time).
- **Verified automated checks:** `dart format .`, `flutter analyze`, 128 Flutter tests, and 2 FastAPI mock contract tests pass in the Phase 8 environment.
- **Written and tested in Dart:** local-first inventory, date validation, scan orchestration, reminder persistence/scheduling code, feedback queueing, station persistence/polling, settings, and accessibility adapters.
- **Runnable development services:** `backend/mock` exposes the documented contract and returns deterministic packaging, recognition, feedback, and station fixtures. Development mode uses named Firebase fakes when Firebase is disabled.
- **Not verified:** the APK has not been installed or launched on Android; camera, ML Kit, notification reboot recovery, TTS/haptics, Firebase, Google Sign-In, and ESP32 firmware have not run on hardware. `integration_test/scan_flow_test.dart` has never run on an Android target.
- **Not implemented:** there is no trained YOLOv8 detector, real OpenCV pipeline, Real-ESRGAN/Restormer model, real multi-frame fusion backend, PaddleOCR service, or production CV API. The mock response is not a research result.

Read `docs/STATE.md` before relying on any behavior claim.

## Components

- **Flutter mobile app:** Android-first scanning and inventory workflow. An iOS project tree exists, but it has not been built or tested.
- **FastAPI mock:** a runnable contract fixture while the real CV/ML backend is developed.
- **ESP32-S3 station skeleton:** OV5640 autofocus, cross-polarized LED-ring, Wi-Fi provisioning, and JPEG-upload source code; it has not been compiled or flashed.

## Setup

Use Flutter **3.38.4** with Dart **3.10.3** and JDK **17**. The exact working Android/Gradle/Python matrix and prior Gradle diagnosis are in `docs/ENVIRONMENT.md`.

For a zero-to-running setup, Android SDK/emulator creation, mock-server commands, physical-device scan procedure, and troubleshooting, follow `docs/SETUP.md`. Agent-specific architectural and verification rules live in `AGENTS.md`.

## Quick development run

1. Fetch Flutter packages:

   ```powershell
   flutter pub get
   ```

2. Start the mock in a separate terminal:

   ```powershell
   Push-Location backend/mock
   python -m venv .venv
   .\.venv\Scripts\Activate.ps1
   python -m pip install -r requirements.txt
   python -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
   ```

3. Run the Android development flavor on an emulator:

   ```powershell
   flutter run --flavor dev --dart-define=FLAVOR=dev --dart-define=API_BASE_URL=http://10.0.2.2:8000 --dart-define=ENABLE_FIREBASE=false
   ```

`10.0.2.2` reaches the host from a standard Android emulator. For a physical device, substitute a reachable LAN IP and allow port 8000 through the host firewall.

## Flavors

| Flavor | Android application ID | Backend intent | Firebase default |
| --- | --- | --- | --- |
| `dev` | `com.expiro.expiro.dev` | local mock | disabled |
| `staging` | `com.expiro.expiro.staging` | shared staging API | opt in |
| `prod` | `com.expiro.expiro` | production API | opt in |

```powershell
# Development
flutter run --flavor dev --dart-define=FLAVOR=dev --dart-define=API_BASE_URL=http://10.0.2.2:8000 --dart-define=ENABLE_FIREBASE=false

# Staging (requires a real service and Firebase configuration)
flutter run --flavor staging --dart-define=FLAVOR=staging --dart-define=API_BASE_URL=https://<staging-host> --dart-define=ENABLE_FIREBASE=true

# Verified build shape; only dev debug has been built in this repository.
flutter build apk --debug --flavor dev --dart-define=FLAVOR=dev --dart-define=API_BASE_URL=http://10.0.2.2:8000 --dart-define=ENABLE_FIREBASE=false
```

## Firebase status

Firebase is optional and disabled in the verified `dev` run. The source contains adapters for Firebase Auth, Firestore sync, and FCM behind interfaces, but no Firebase project or device configuration has been verified. To configure it, create platform app registrations, enable Email/Password, Google, Firestore, and Messaging, add Android SHA fingerprints, and supply native configuration files outside Git or all required `FIREBASE_*` Dart defines. Never commit Firebase JSON, signing keys, service accounts, or endpoint credentials.

The resolved `google_sign_in` is **6.3.0**, and `firebase_authentication_gateway.dart` correctly uses its v6 API. Do not upgrade to v7 without the migration decision in `docs/ADR/0016-flutter-upgrade-decision.md`.

## Verification commands

```powershell
dart format .
flutter analyze
flutter test
Push-Location backend/mock
python -m unittest discover -s tests -v
Pop-Location

# Requires an Android emulator or physical device; never run in this repository yet.
flutter test integration_test/scan_flow_test.dart
```

`Makefile` wraps common commands. GitHub Actions is configured to run format, analysis, Flutter tests, mock tests, an Android integration target, and a dev APK build with the known Flutter 3.38.4 baseline; no workflow result was verified in this stabilization pass.

## Documentation

- `AGENTS.md` — canonical instructions for human and AI contributors.
- `docs/STATE.md` — verified behavior, fakes, and risks.
- `docs/SETUP.md` — fresh-clone setup and first-device procedure.
- `docs/ROADMAP.md` — dependency-ordered remaining work, including the real recognition backend.
- `docs/ARCHITECTURE.md` — layer rules and data flow.
- `docs/API_CONTRACT.md` and `openapi.yaml` — mobile, backend, and station contract.
- `docs/MANUAL-TEST-PLAN.md` — reboot-safe reminder validation.
- `docs/EVALUATION.md` — dataset protocol and research metrics.
- `docs/ADR/` — architecture decisions, including Android-build stabilization and upgrade analysis.

## Privacy and safety

Low-confidence expiry results are not auto-saved. Confirmation evidence is queued without source imagery or user identity before any optional upload. The mock server intentionally discards image payloads after it generates deterministic fixtures.