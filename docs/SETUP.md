# Expiro Setup

This guide starts the Android `dev` flavor with either the deterministic FastAPI mock or the real local classical-CV/PaddleOCR service. It is based on the toolchain that produced the verified APKs in `docs/ENVIRONMENT.md`. No APK has been launched on an Android device in this repository, so the device procedures below are instructions to execute, not completed verification.

## 1. Install prerequisites

Use the known-working baseline rather than the newest toolchain:

| Requirement | Version / action |
| --- | --- |
| Flutter | 3.38.4 stable, containing Dart 3.10.3 |
| Java | JDK 17; verification used Eclipse Temurin 17.0.15+6 |
| Android | Android Studio, platform-tools, emulator, SDK platform android-36, build-tools 35.0.1, NDK 28.2.13676358 |
| Python | 3.12.10 or compatible 3.12 |
| ESP-IDF | 5.x only when working on station firmware |

Download Flutter from the official archive, extract it outside the repository, and put its `bin` directory on `PATH`. Do not select Flutter 3.27.x: `pubspec.yaml` requires Dart `^3.10.3`. On the verified Windows workstation the Flutter directory name is stale, but `flutter --version` reports 3.38.4.

Install Android Studio, then open **More Actions -> SDK Manager** and install:

1. Android SDK Platform 36.
2. Android SDK Build-Tools 35.0.1 and Android SDK Platform-Tools.
3. Android Emulator and Android SDK Command-line Tools (latest).
4. Android NDK (Side by side) 28.2.13676358.

## 2. Clone and configure Java

### Windows PowerShell

```powershell
# Replace both placeholders before executing.
git clone <repo-url> expiro
Set-Location expiro
$env:JAVA_HOME = '<JDK17_HOME>'
[Environment]::SetEnvironmentVariable('JAVA_HOME', $env:JAVA_HOME, 'User')
flutter config --jdk-dir="$env:JAVA_HOME"
flutter --version
flutter doctor -v
```

Open a new PowerShell after persistent environment changes. The verification workstation used:

```text
C:\Program Files\Eclipse Adoptium\jdk-17.0.15.6-hotspot
```

### macOS zsh

```bash
git clone <repo-url> expiro
cd expiro
export JAVA_HOME="$(/usr/libexec/java_home -v 17)"
flutter config --jdk-dir="$JAVA_HOME"
flutter --version
flutter doctor -v
```

### Linux bash

```bash
git clone <repo-url> expiro
cd expiro
export JAVA_HOME="<JDK17_HOME>"
export PATH="$JAVA_HOME/bin:$PATH"
flutter config --jdk-dir="$JAVA_HOME"
flutter --version
flutter doctor -v
```

## 3. Create an Android emulator

The emulator is enough for UI boot and integration-test work. Use a physical device for camera, ML Kit, notification reboot, TTS, vibration, and Google Sign-In validation.

1. Open Android Studio **Device Manager -> Create device**.
2. Select a Pixel hardware profile.
3. Download/select an API 35 Google APIs x86_64 image.
4. Name it `expiro_api_35`, start it, then confirm `adb devices` lists it.

On Windows, the command-line equivalent is:

```powershell
$SdkRoot = $env:ANDROID_SDK_ROOT
& "$SdkRoot\cmdline-tools\latest\bin\sdkmanager.bat" --licenses
& "$SdkRoot\cmdline-tools\latest\bin\sdkmanager.bat" "platform-tools" "emulator" "platforms;android-36" "build-tools;35.0.1" "ndk;28.2.13676358" "system-images;android-35;google_apis;x86_64"
& "$SdkRoot\cmdline-tools\latest\bin\avdmanager.bat" create avd -n expiro_api_35 -k "system-images;android-35;google_apis;x86_64" -d pixel_6
& "$SdkRoot\emulator\emulator.exe" -avd expiro_api_35
adb devices
```

## 4. Fetch Flutter packages

From the repository root:

```powershell
flutter pub get
```

## 5. Start one backend

Both backends preserve the HTTP fields Flutter consumes. Do **not** run both on port 8000.

### Option A: deterministic mock (fastest offline development)

```powershell
Push-Location backend/mock
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install --upgrade pip
python -m pip install -r requirements.txt
python -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

The mock returns deterministic product, recognition, feedback, and station fixtures. It does not run CV or OCR.

### Option B: real local classical-CV and PaddleOCR service

```powershell
Push-Location backend/service
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install --upgrade pip
python -m pip install -r requirements.txt
python -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

On macOS/Linux, activate either virtual environment with `source .venv/bin/activate`. The service's first real OCR request downloads public PaddleOCR models into the user's PaddleX cache. CI and unit tests set `EXPIRO_OCR_ENGINE=fake`; leave it unset for real experiments. The Windows verifier required the non-oneDNN flags already encoded in `PaddleOcrEngine`.

In a second terminal, confirm whichever backend you selected:

```powershell
Invoke-RestMethod http://127.0.0.1:8000/health
```

## 6. Run the Android dev flavor

With an emulator running, execute from the repository root:

```powershell
flutter run --flavor dev --dart-define=FLAVOR=dev --dart-define=API_BASE_URL=http://10.0.2.2:8000 --dart-define=ENABLE_FIREBASE=false
```

`10.0.2.2` reaches the host only from the standard Android emulator. For a USB-connected physical phone, forward port 8000 with `adb reverse` (re-run after every USB replug; LAN IP + firewall does not work on the verification workstation):

```powershell
adb reverse tcp:8000 tcp:8000
flutter run --flavor dev --dart-define=FLAVOR=dev --dart-define=API_BASE_URL=http://127.0.0.1:8000 --dart-define=ENABLE_FIREBASE=false
```

The `dev` manifest permits cleartext HTTP for that local development path; staging and production do not.

Development intentionally selects Firebase fakes with `ENABLE_FIREBASE=false`, so no Firebase project is required for first boot.

## 7. First real-phone scan procedure

1. Start the real service from option B if the goal is genuine cloud OCR; use the mock only for transport/UI development.
2. Install/run the dev flavor on a physical Android phone and accept the camera permission prompt.
3. From Scanner, centre a package date panel, follow the guidance overlay, and press **Capture 7 frames**.
4. Review the returned raw OCR evidence, local `DateValidationEngine` explanation, and confirmation UI. Do not claim success if the service returns `NO_READ` or the model has not downloaded.
5. Confirm an item and verify it appears after an app restart. Schedule a reminder, but do not claim reboot persistence until `docs/MANUAL-TEST-PLAN.md` is completed.
6. Complete every PASS/FAIL field in `docs/DEVICE-SMOKE-TEST.md`. Record device model, Android version, backend URL, model-download outcome, and failures in `docs/BACKLOG.md`.

The repository currently has no recorded successful camera/ML Kit scan on hardware, and no real packaging benchmark for the new service.

## 8. Collect research data

Read `docs/DATA-COLLECTION.md` before photographing products. The workflow is:

```powershell
backend\service\.venv\Scripts\python.exe dataset\tools\label_helper.py --photos data\photos --labels data\labels\labels.jsonl
backend\service\.venv\Scripts\python.exe dataset\tools\build_manifest.py --photos data\photos --labels data\labels\labels.jsonl --output data\manifests\expiro-v1.json
```

Do not commit `data/`, `results/`, model weights, or raw packaging photos.

## 9. Build and verify

Run the full check set before a handoff:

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

Build the directly installable arm64 dev-demo artifact for a USB-connected physical phone (run `adb reverse tcp:8000 tcp:8000` after every USB replug; use `10.0.2.2` only when the target is an emulator):

```powershell
flutter build apk --debug --split-per-abi --target-platform android-arm64 --flavor dev --dart-define=FLAVOR=dev --dart-define=API_BASE_URL=http://127.0.0.1:8000 --dart-define=ENABLE_FIREBASE=false
```

Run the Android integration test only with an emulator/device attached:

```powershell
flutter test integration_test/scan_flow_test.dart
```

## Troubleshooting

| Symptom | Check / repair |
| --- | --- |
| `flutter pub get` rejects the SDK | Run `flutter --version`; use Flutter 3.38.4/Dart 3.10.3 or another Flutter carrying Dart 3.10.3+. |
| Gradle cannot find Java | Set `JAVA_HOME` to JDK 17 and run `flutter config --jdk-dir="$env:JAVA_HOME"`. |
| D8/Kotlin build failure or 512 MB heap | Keep `android/gradle.properties` UTF-8 without a BOM. It intentionally sets a 4 GB heap, two workers, and disables Kotlin incremental compilation. |
| Mock/service is unreachable from emulator or phone | Use `http://10.0.2.2:8000` on an Android emulator. On a USB-connected physical phone, run `adb reverse tcp:8000 tcp:8000` (re-run after every USB replug; LAN IP + firewall does not work here) and use `http://127.0.0.1:8000`. Run only one backend on port 8000. |
| PaddleOCR first request is slow/fails | Ensure internet access for the initial model download, keep `EXPIRO_OCR_ENGINE` unset, and read the typed `ocr_error` in service metadata. The verified Windows configuration disables oneDNN internally. |
| Camera preview fails | Use a physical Android device and grant camera permission. This path has not been hardware-tested in this repository. |
| Google Sign-In/Firebase fails | Leave `ENABLE_FIREBASE=false` for dev, or configure Firebase/SHA fingerprints. `google_sign_in` is v6.3.0; do not use v7 examples without ADR 0016 approval. |
| Integration test cannot run | Boot an Android emulator or attach a device. It has not run on Android in this repository. |
| iOS build is needed | Use macOS/Xcode and establish a separate iOS baseline. |