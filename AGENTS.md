# Expiro Agent Guide

Expiro is an offline-first expiry-date recovery capstone. The Flutter app captures a five-to-ten-frame package burst, applies barcode context and confidence-aware pure-Dart validation, and stores confirmed inventory locally. `backend/mock` is the deterministic FastAPI contract fixture; `backend/service` is the real local classical-CV, burst-fusion, heuristic-region, and PaddleOCR service; `firmware/esp32_scan_station` is an ESP32-S3/OV5640/cross-polarized LED station skeleton. No trained Expiro YOLO detector, super-resolution model, deployed service, or hardware evaluation exists yet.

Antigravity reads this file; repeatable procedures live in `.agents/workflows/`.

## Read first

1. `docs/STATE.md` for verified versus unverified behavior.
2. `docs/ENVIRONMENT.md` for the proven Android toolchain and build diagnosis.
3. `docs/ARCHITECTURE.md`, `docs/BACKLOG.md`, and every file in `docs/ADR/` before changing architecture.
4. `docs/ROADMAP.md` before taking unplanned feature or research work.
5. `docs/DATA-COLLECTION.md` before changing labels, manifests, evaluation, or model-training plans.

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

Install Flutter 3.38.4, JDK 17, Android Studio plus the SDK components above, and Python 3.12. See `docs/SETUP.md` for Android Studio and emulator details.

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
Deactivate

python -m venv backend/service/.venv
.\backend\service\.venv\Scripts\Activate.ps1
python -m pip install --upgrade pip
python -m pip install -r backend/service/requirements.txt
Deactivate
```

### macOS zsh

```bash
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
deactivate
python3 -m venv backend/service/.venv
source backend/service/.venv/bin/activate
python -m pip install --upgrade pip
python -m pip install -r backend/service/requirements.txt
deactivate
```

### Linux bash

```bash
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
deactivate
python3 -m venv backend/service/.venv
source backend/service/.venv/bin/activate
python -m pip install --upgrade pip
python -m pip install -r backend/service/requirements.txt
deactivate
```

## Run the development stack

Run **one** backend on port 8000.

### Deterministic mock

```powershell
Push-Location backend/mock
.\.venv\Scripts\python.exe -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

### Real local recognition service

```powershell
Push-Location backend/service
.\.venv\Scripts\python.exe -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

The real service uses `PaddleOcrEngine` by default. The first real request may download models to the user's PaddleX cache. `EXPIRO_OCR_ENGINE=fake` is only for CI/interface tests; do not use it for experiments. Its Windows CPU configuration intentionally uses `engine="paddle"`, `enable_mkldnn=False`, and `enable_cinn=False` because the default oneDNN path failed locally.

Run the Android `dev` flavor in another terminal (Android emulator):

```powershell
flutter run --flavor dev --dart-define=FLAVOR=dev --dart-define=API_BASE_URL=http://10.0.2.2:8000 --dart-define=ENABLE_FIREBASE=false
```

For a USB-connected physical Android device, forward port 8000 with `adb reverse` (re-run after every USB replug; LAN IP + firewall does not work on this workstation, and `10.0.2.2` is emulator-only):

```powershell
adb reverse tcp:8000 tcp:8000
flutter run --flavor dev --dart-define=FLAVOR=dev --dart-define=API_BASE_URL=http://127.0.0.1:8000 --dart-define=ENABLE_FIREBASE=false
```

`FLAVOR`, `API_BASE_URL`, and `ENABLE_FIREBASE` are required development defines. Firebase-enabled runs additionally need either uncommitted native Firebase files or all of `FIREBASE_API_KEY`, `FIREBASE_APP_ID`, `FIREBASE_MESSAGING_SENDER_ID`, and `FIREBASE_PROJECT_ID` Dart defines.

## Repository map

- `lib/app/` - Material app shell, theme, and router composition.
- `lib/core/` - pure result/failure contracts, configuration, raw-SQL database, network adapters, DI, routing, theme, Firebase and push boundaries.
- `lib/features/<feature>/{domain,data,presentation}/` - feature-first Clean Architecture. Modules: `auth`, `scanner`, `recognition`, `validation`, `inventory`, `reminders`, `iot`, `feedback`, `settings`, and `accessibility`.
- `test/` - unit/widget tests; `integration_test/scan_flow_test.dart` needs Android and has not run on a target here.
- `backend/mock/` - deterministic FastAPI fixture and Python contract tests.
- `backend/service/` - real FastAPI service, composable CV/OCR pipeline, runner/evaluator, and Python tests. Model weights and virtual environments are intentionally ignored.
- `dataset/` - label JSON Schema/example, offline label helper, SKU-safe manifest builder, and tooling tests. Raw `data/` and `results/` stay out of Git.
- `firmware/esp32_scan_station/` - ESP-IDF station skeleton; it has not been compiled/flashed here.
- `docs/` - architecture, ADRs, current state, roadmap, setup, device/manual tests, evaluation, data collection, and backlog.

## Hard rules

- Keep `domain/` Dart-only: import only the Dart SDK and existing local pure-Dart contracts. Never import Flutter, Riverpod, Drift, Dio, Firebase, or a plugin from a domain layer.
- Return `Result<T, Failure>` across every Flutter layer boundary. Never throw exceptions across a Flutter layer boundary.
- Keep Drift **without code generation**. Do not add `@DriftDatabase`, generated table classes, or `drift_dev`. Edit raw SQL in `lib/core/database/app_database.dart` and its part files, then update `test/core/database/app_database_schema_test.dart` and the migration test.
- Use Riverpod 2 with `riverpod_generator`; do not introduce Riverpod 3 syntax or dependencies.
- Keep routes as hand-written immutable descriptors in `lib/core/router/routes/`; there is no `go_router_builder`.
- Keep every file near or below 300 lines, one public Dart class per file, and Dartdoc on all public Dart APIs explaining why.
- Keep every `Fake*` class as a working implementation. Never replace one with an empty method body or `UnimplementedError`. The only intentional `NotImplementedError` is `YoloRegionDetector` until a versioned ONNX model exists.
- Do not alter `openapi.yaml` unless the mobile, mock, service, and station contract change is backward-compatible and documented. The real service may add fields only when the Flutter gateway demonstrably ignores them.
- Never commit secrets, `google-services.json`, `GoogleService-Info.plist`, signing keys, raw dataset photos/labels, generated results, PaddleOCR/YOLO weights, or real Firebase values.
- Never add a `TODO` without a matching actionable entry in `docs/BACKLOG.md`.
- Do not upgrade Flutter, Riverpod, Drift, routing, or notification dependencies without ADR 0016's go/no-go criteria and a recorded decision.

## Done gate

Run focused tests first, then all of these before declaring a change complete (use PowerShell 7, Git Bash, or run each command separately in Windows PowerShell 5.1):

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

Always clear `EXPIRO_OCR_ENGINE` after running service tests: a leftover `EXPIRO_OCR_ENGINE=fake` silently invalidates subsequent real-OCR experiments.

For Android-facing changes also build the dev APK:

```powershell
flutter build apk --debug --flavor dev --dart-define=FLAVOR=dev --dart-define=API_BASE_URL=http://10.0.2.2:8000 --dart-define=ENABLE_FIREBASE=false
```

For real OCR changes, run a deliberate `PaddleOcrEngine` smoke inference and document whether the model was downloaded/cache-hit, OS/CPU, token output, and latency. Never call an unmeasured synthetic result an accuracy result.

## Common failure modes

- **Gradle stalls or exits before configuration:** set `JAVA_HOME` and `flutter config --jdk-dir` to JDK 17. Do not infer the JDK from a stale environment variable. `docs/ENVIRONMENT.md` contains the proven baseline.
- **D8 runs out of memory:** preserve `android/gradle.properties` as UTF-8 **without a BOM**; its first `org.gradle.jvmargs` line supplies the 4 GB heap. Do not re-enable Kotlin incremental compilation without addressing the cache-root issue.
- **Offline Gradle configuration fails:** `flutter_timezone` 5.1.0 resolves legacy AGP artifacts once online. Inspect proxy/offline settings and the specific cache entry before deleting any Gradle cache; a clean online dependency resolution is the first repair step.
- **PaddleOCR model load or inference fails:** leave `EXPIRO_OCR_ENGINE` unset, allow the first model download, inspect `processing_metadata.ocr_error`, and preserve the verified non-oneDNN settings in `backend/service/pipeline/ocr.py`. Do not silently switch to `FakeOcrEngine` for an experiment.
- **Real service is slow:** current timing is only a synthetic workstation observation. Profile real burst latency, model warmup, and concurrency before demo/deployment claims.
- **Camera, ML Kit, TTS, notifications, or Google Sign-In fails:** these paths require a physical Android device and project-specific permissions/configuration. They remain hardware-unverified.
- **The scan-flow integration test does not start:** start an Android emulator or attach a device first. It uses service-level fakes and is not proof of camera or ML Kit behavior.
- **The app cannot reach a backend:** `10.0.2.2` works only from an Android emulator. On a USB-connected physical device, run `adb reverse tcp:8000 tcp:8000` (re-run after every USB replug; LAN IP + firewall does not work here) and launch with `flutter run --flavor dev --dart-define=FLAVOR=dev --dart-define=API_BASE_URL=http://127.0.0.1:8000 --dart-define=ENABLE_FIREBASE=false`. Run only one backend on port 8000.
- **Recognition appears implausibly successful:** determine whether `API_BASE_URL` targets `backend/mock` or `backend/service`; mock evidence is deterministic and never a research result.