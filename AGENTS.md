# Expiro Agent Guide

Expiro is an offline-first expiry-date recovery capstone. The Flutter mobile app captures a five-to-ten-frame package burst, applies barcode context and confidence-aware date validation, then stores confirmed inventory locally. `backend/mock` is a FastAPI contract mock for the future CV/ML service, and `firmware/esp32_scan_station` is an ESP32-S3/OV5640/cross-polarized LED station skeleton. The real YOLOv8, enhancement, multi-frame fusion, and PaddleOCR pipeline does not exist yet.

## Read first

1. `docs/STATE.md` for verified versus unverified behavior.
2. `docs/ENVIRONMENT.md` for the proven Android toolchain and build diagnosis.
3. `docs/ARCHITECTURE.md`, `docs/BACKLOG.md`, and every file in `docs/ADR/` before changing architecture.
4. `docs/ROADMAP.md` before taking unplanned feature or research work.

## Known-working toolchain

Use this baseline until the go criteria in `docs/ADR/0016-flutter-upgrade-decision.md` are met:

| Tool | Verified version |
| --- | --- |
| Flutter | 3.38.4 stable |
| Dart | 3.10.3 |
| JDK | Eclipse Temurin 17.0.15+6 |
| Gradle wrapper | 8.14 |
| Android Gradle Plugin | 8.11.1 |
| Kotlin Gradle Plugin | 2.2.20 |
| Android SDK / platform / build tools | 35.0.1 / android-36 / 35.0.1 |
| Android NDK | 28.2.13676358 |
| Python | 3.12.10 |

The downloaded Flutter directory on the verified Windows workstation is misleadingly named `flutter_windows_3.27.4-stable`; use `flutter --version`, not the directory name. Flutter 3.27.x cannot satisfy this repository's Dart `^3.10.3` constraint.

## Fresh clone setup

Install Flutter 3.38.4, a JDK 17 installation, Android Studio plus the SDK components above, and Python 3.12 before running these commands. See `docs/SETUP.md` for Android Studio and emulator creation details.

### Windows PowerShell

```powershell
# Replace <repo-url> and <JDK17_HOME> once, then open a new terminal after setx.
git clone <repo-url> expiro
Set-Location expiro
$env:JAVA_HOME = '<JDK17_HOME>'
[Environment]::SetEnvironmentVariable('JAVA_HOME', $env:JAVA_HOME, 'User')
flutter config --jdk-dir="$env:JAVA_HOME"
flutter doctor -v
flutter pub get
python -m venv backend/mock/.venv
.\backend\mock\.venv\Scripts\Activate.ps1
python -m pip install --upgrade pip
python -m pip install -r backend/mock/requirements.txt
```

### macOS zsh

```bash
# Replace <repo-url>; Flutter must already be on PATH.
git clone <repo-url> expiro
cd expiro
export JAVA_HOME="$(/usr/libexec/java_home -v 17)"
flutter config --jdk-dir="$JAVA_HOME"
flutter doctor -v
flutter pub get
python3 -m venv backend/mock/.venv
source backend/mock/.venv/bin/activate
python -m pip install --upgrade pip
python -m pip install -r backend/mock/requirements.txt
```

### Linux bash

```bash
# Replace <repo-url> and <JDK17_HOME>; Flutter must already be on PATH.
git clone <repo-url> expiro
cd expiro
export JAVA_HOME="<JDK17_HOME>"
export PATH="$JAVA_HOME/bin:$PATH"
flutter config --jdk-dir="$JAVA_HOME"
flutter doctor -v
flutter pub get
python3 -m venv backend/mock/.venv
source backend/mock/.venv/bin/activate
python -m pip install --upgrade pip
python -m pip install -r backend/mock/requirements.txt
```

## Run the development stack

Start the mock in one terminal from the repository root:

```powershell
Push-Location backend/mock
python -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
Pop-Location
```

Run the Android `dev` flavor on an emulator in another terminal:

```powershell
flutter run --flavor dev --dart-define=FLAVOR=dev --dart-define=API_BASE_URL=http://10.0.2.2:8000 --dart-define=ENABLE_FIREBASE=false
```

`FLAVOR`, `API_BASE_URL`, and `ENABLE_FIREBASE` are the required development defines. `10.0.2.2` is only for the standard Android emulator; use the workstation LAN address on a physical device. Firebase-enabled runs additionally need either uncommitted native Firebase files or all of `FIREBASE_API_KEY`, `FIREBASE_APP_ID`, `FIREBASE_MESSAGING_SENDER_ID`, and `FIREBASE_PROJECT_ID` as Dart defines. `ENABLE_NETWORK_LOGGING` is optional and defaults to true outside production.

## Repository map

- `lib/app/` — Material app shell, theme, router composition.
- `lib/core/` — pure result/failure contracts, configuration, raw-SQL database, network adapters, DI, routing, theme, Firebase and push boundaries.
- `lib/features/<feature>/{domain,data,presentation}/` — feature-first Clean Architecture. The modules are `auth`, `scanner`, `recognition`, `validation`, `inventory`, `reminders`, `iot`, `feedback`, `settings`, and `accessibility`.
- `test/` — unit and widget tests; `integration_test/scan_flow_test.dart` requires Android and has not run on a device in this repository.
- `backend/mock/` — runnable FastAPI fixtures and its Python contract tests; `openapi.yaml` is the shared HTTP contract.
- `firmware/esp32_scan_station/` — ESP-IDF station skeleton; it has not been compiled or flashed here.
- `docs/` — architecture, ADRs, current state, roadmap, setup, manual tests, evaluation protocol, and backlog.

## Hard rules

- Keep `domain/` Dart-only: import only the Dart SDK and existing local pure-Dart contracts. Never import Flutter, Riverpod, Drift, Dio, Firebase, or a plugin from a domain layer.
- Return `Result<T, Failure>` across every layer boundary. Never throw exceptions across a layer boundary.
- Keep the current Drift runtime-only raw-SQL baseline in `main`. Do not add `@DriftDatabase`, generated table classes, or `drift_dev` until an approved migration proves a compatible generator graph and data preservation; ADR 0017 records the current analyzer conflict. Edit raw SQL in `lib/core/database/app_database.dart` and its part files, then update `test/core/database/app_database_schema_test.dart` and the migration test.
- Keep Riverpod 2 with `riverpod_generator` on `main` until a planned migration is approved. Riverpod 3 is not blocked by Flutter 3.38.4; the tested Riverpod generator 3 plus current Drift dev graph conflicts on analyzer ranges (ADR 0017).
- Keep routes as hand-written immutable descriptors in `lib/core/router/routes/` on `main`. `go_router_builder` is an optional future migration, not a Flutter 3.27.4 prohibition; ADR 0017 did not independently resolve it because the combined experiment stopped earlier.
- Keep every file near or below 300 lines, one public class per file, and Dartdoc on every public API explaining why it exists.
- Keep every `Fake*` class as a working implementation. Never replace one with an empty method body or `UnimplementedError`.
- Never commit secrets, `google-services.json`, `GoogleService-Info.plist`, signing keys, or real Firebase values.
- Never add a `TODO` without a matching actionable entry in `docs/BACKLOG.md`.
- Do not upgrade Flutter, Riverpod, Drift, routing, or notification dependencies without satisfying ADR 0016's go/no-go criteria, reviewing ADR 0017's evidence, and recording the resulting decision.

## Done gate

Run these before declaring any change complete (use PowerShell 7, Git Bash, or run each command separately in Windows PowerShell 5.1):

```bash
dart format . && flutter analyze && flutter test
cd backend/mock && python -m unittest discover -s tests -v
```

Run the most relevant focused tests first. For Android-facing changes, also build the dev APK:

```powershell
flutter build apk --debug --flavor dev --dart-define=FLAVOR=dev --dart-define=API_BASE_URL=http://10.0.2.2:8000 --dart-define=ENABLE_FIREBASE=false
```

## Common failure modes

- **Gradle stalls or exits before configuration:** set `JAVA_HOME` and `flutter config --jdk-dir` to JDK 17. Do not infer the JDK from a stale environment variable. `docs/ENVIRONMENT.md` contains the exact known-good path from the verified workstation.
- **D8 runs out of memory:** preserve `android/gradle.properties` as UTF-8 **without a BOM**; its first `org.gradle.jvmargs` line supplies the 4 GB heap. Do not re-enable Kotlin incremental compilation without addressing the C:/A: cache-root issue.
- **Offline Gradle configuration fails:** `flutter_timezone` 5.1.0 resolves legacy AGP artifacts once online. Inspect proxy/offline settings and the specific cache entry before deleting any Gradle cache; a clean online dependency resolution is the first repair step.
- **Camera, ML Kit, TTS, notifications, or Google Sign-In fails:** these paths need a physical Android device and project-specific permissions/configuration. They are written but not hardware-verified.
- **The scan-flow integration test does not start:** start an Android emulator or attach a device first. It uses service-level fakes and is not proof of camera or ML Kit behavior.
- **The app cannot reach the mock:** use `10.0.2.2` only from an Android emulator, not a physical device or desktop browser.
- **Recognition appears implausibly successful:** the mock server returns deterministic fixtures and the packaging-template repository is a `Fake*`; no real CV/ML backend is present.