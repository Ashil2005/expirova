# Expiro

Expiro is an offline-first, AI-assisted expiry-date recovery capstone for degraded product packaging. The Flutter app captures a five-to-ten-frame burst, applies barcode-derived context and confidence-aware pure-Dart validation, and requires human confirmation when evidence is weak.

## What works today

- **Verified Android builds:** Phase 8 produced the universal `devDebug` APK. Phase 9 also produced an arm64 debug APK (115.11 MiB) and an unsigned arm64 release APK (41.50 MiB); exact commands and artifact paths are in `docs/ENVIRONMENT.md`.
- **Verified automated checks:** `dart format .`, `flutter analyze`, and 131 Flutter tests pass. `backend/mock` has 2 passing contract tests; `backend/service` has 24 passing unit/API tests; dataset tooling has 3 passing tests.
- **Real cloud recognition path:** `backend/service` performs actual JPEG decoding, EXIF normalization, classical OpenCV preprocessing, burst fusion, heuristic date-region selection, and pre-trained PaddleOCR. A local synthetic five-frame run recovered `EXP 31/08/2027`; this is not yet a packaging accuracy result or a deployment claim.
- **Offline development fallback:** `backend/mock` remains a deterministic contract fixture. Select mock or real service only by `API_BASE_URL`; Flutter's gateway needs no code change.
- **Written and tested in Dart:** local-first inventory, date validation, scan orchestration, permission/diagnostics UI, reminder persistence/scheduling code, feedback queueing, station persistence/polling, settings, and accessibility adapters.
- **Still unverified:** no built APK has been launched on an Android device; camera, ML Kit, notification reboot recovery, TTS/haptics, Firebase, Google Sign-In, and ESP32 firmware have not run on hardware. `integration_test/scan_flow_test.dart` has never run on an Android target.
- **Still missing:** no trained YOLOv8 detector, labelled real-product dataset, accuracy experiment, Real-ESRGAN/Restormer model, authenticated/deployed CV service, production template catalog, or ESP32 hardware result exists.

Read `docs/STATE.md` before relying on any behavior claim.

## Components

- **Flutter mobile app:** Android-first scanning and inventory workflow. An iOS project tree exists but has not been built or tested.
- **FastAPI services:** `backend/mock` is the deterministic contract fixture; `backend/service` is the real local classical-CV/PaddleOCR service.
- **ESP32-S3 station skeleton:** OV5640 autofocus, cross-polarized LED-ring, Wi-Fi provisioning, and JPEG-upload source code; it has not been compiled or flashed.

## Setup

Use Flutter **3.38.4** with Dart **3.10.3**, JDK **17**, and Python **3.12.10**. The exact Android/Gradle/Python matrix and prior Gradle diagnosis are in `docs/ENVIRONMENT.md`.

For Android SDK/emulator creation, service setup, physical-device procedure, dataset collection, and troubleshooting, read `docs/SETUP.md`, `docs/DEVICE-SMOKE-TEST.md`, and `docs/DATA-COLLECTION.md`. Agent-specific architectural and verification rules live in `AGENTS.md`.

## Quick development run

1. Fetch Flutter packages:

   ```powershell
   flutter pub get
   ```

2. Start **one** backend on port 8000.

   **Deterministic offline mock:**

   ```powershell
   Push-Location backend/mock
   python -m venv .venv
   .\.venv\Scripts\Activate.ps1
   python -m pip install -r requirements.txt
   python -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
   ```

   **Real local classical-CV/PaddleOCR service:**

   ```powershell
   Push-Location backend/service
   python -m venv .venv
   .\.venv\Scripts\Activate.ps1
   python -m pip install -r requirements.txt
   python -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
   ```

   The real service lazily downloads PaddleOCR models at the first real scan. CI uses `EXPIRO_OCR_ENGINE=fake`; do not use that mode for experiments.

3. Run the Android development flavor on an emulator:

   ```powershell
   flutter run --flavor dev --dart-define=FLAVOR=dev --dart-define=API_BASE_URL=http://10.0.2.2:8000 --dart-define=ENABLE_FIREBASE=false
   ```

`10.0.2.2` reaches the host from a standard Android emulator. For a physical device, substitute a reachable LAN IP and allow port 8000 through the host firewall. The `dev` manifest permits cleartext HTTP only for this development flow.

## Flavors

| Flavor | Android application ID | Backend intent | Firebase default |
| --- | --- | --- | --- |
| `dev` | `com.expiro.expiro.dev` | local mock or local service | disabled |
| `staging` | `com.expiro.expiro.staging` | shared staging service | opt in |
| `prod` | `com.expiro.expiro` | authenticated production service | opt in |

```powershell
# Development
flutter run --flavor dev --dart-define=FLAVOR=dev --dart-define=API_BASE_URL=http://10.0.2.2:8000 --dart-define=ENABLE_FIREBASE=false

# Staging (requires a real service and Firebase configuration)
flutter run --flavor staging --dart-define=FLAVOR=staging --dart-define=API_BASE_URL=https://<staging-host> --dart-define=ENABLE_FIREBASE=true

# Directly installable phone-demo artifact
flutter build apk --debug --split-per-abi --target-platform android-arm64 --flavor dev --dart-define=FLAVOR=dev --dart-define=API_BASE_URL=http://<LAN-IP>:8000 --dart-define=ENABLE_FIREBASE=false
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

Push-Location backend/service
$env:EXPIRO_OCR_ENGINE = 'fake'
.\.venv\Scripts\python.exe -m unittest discover -s tests -v
Pop-Location

backend\service\.venv\Scripts\python.exe -m unittest discover -s dataset\tests -v

# Requires an Android emulator or physical device; never run on Android in this repository yet.
flutter test integration_test/scan_flow_test.dart
```

`Makefile` wraps common Flutter commands. GitHub Actions configuration has not been observed running from this repository.

## Documentation

- `AGENTS.md` - canonical instructions for human and AI contributors.
- `docs/STATE.md` - verified behavior, fakes, and risks.
- `docs/SETUP.md` - fresh-clone setup and first-device procedure.
- `docs/DEVICE-SMOKE-TEST.md` - physical-phone test sequence.
- `docs/DATA-COLLECTION.md` - product-photo protocol, labels, and experiment commands.
- `docs/ROADMAP.md` - dependency-ordered remaining work, including the real recognition backend.
- `docs/ARCHITECTURE.md` - layer rules and data flow.
- `docs/API_CONTRACT.md` and `openapi.yaml` - mobile, backend, and station contract.
- `docs/MANUAL-TEST-PLAN.md` - reboot-safe reminder validation.
- `docs/EVALUATION.md` - research metrics and reporting protocol.
- `docs/ADR/` - architecture decisions, including Android-build stabilization and upgrade analysis.

## Privacy and safety

Low-confidence expiry results are not auto-saved. Confirmation evidence is queued without source imagery or user identity before any optional upload. The mock intentionally emits fixtures. The real local service processes supplied images in memory for the request but does **not** yet implement production authentication, persistent retention, or deletion policy; do not deploy it with user images until roadmap item 9 is complete.