# Expiro Setup

This guide starts the Android `dev` flavor and FastAPI mock from a fresh clone. It is based on the toolchain that produced the verified debug APK in `docs/ENVIRONMENT.md`. The APK has **not** been launched on an Android device in this repository, so the camera, ML Kit, notification, and Firebase sections below are procedures to execute, not completed verification.

## 1. Install prerequisites

Use the known-working baseline rather than the newest toolchain:

| Requirement | Version / action |
| --- | --- |
| Flutter | 3.38.4 stable, containing Dart 3.10.3 |
| Java | JDK 17; the verified build used Eclipse Temurin 17.0.15+6 |
| Android | Android Studio, platform-tools, emulator, SDK platform android-36, build-tools 35.0.1, NDK 28.2.13676358 |
| Python | 3.12.10 or compatible 3.12 |
| ESP-IDF | 5.x only when working on the station firmware |

Download Flutter from the official archive, extract it outside the repository, and put its `bin` directory on `PATH`. Do not select Flutter 3.27.x: `pubspec.yaml` requires Dart `^3.10.3`. On the verified Windows workstation the Flutter directory name is stale, but `flutter --version` reports 3.38.4.

Install Android Studio, then open **More Actions → SDK Manager** and install:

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

Open a new PowerShell after `setx`/persistent environment changes. The verified workstation used:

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

The emulator is sufficient for boot/UI and integration-test work. Use a physical device for camera, ML Kit, notification-reboot, TTS, vibration, and Google Sign-In validation.

### Android Studio UI

1. Open **Device Manager → Create device**.
2. Select a Pixel hardware profile.
3. Download/select an API 35 Google APIs x86_64 image.
4. Name it `expiro_api_35`, start it, then confirm `adb devices` lists it.

### Command-line alternative

On Windows, set `ANDROID_SDK_ROOT` to the SDK path shown by Android Studio first (normally `$env:LOCALAPPDATA\Android\Sdk`), then run:

```powershell
$SdkRoot = $env:ANDROID_SDK_ROOT
& "$SdkRoot\cmdline-tools\latest\bin\sdkmanager.bat" --licenses
& "$SdkRoot\cmdline-tools\latest\bin\sdkmanager.bat" "platform-tools" "emulator" "platforms;android-36" "build-tools;35.0.1" "ndk;28.2.13676358" "system-images;android-35;google_apis;x86_64"
& "$SdkRoot\cmdline-tools\latest\bin\avdmanager.bat" create avd -n expiro_api_35 -k "system-images;android-35;google_apis;x86_64" -d pixel_6
& "$SdkRoot\emulator\emulator.exe" -avd expiro_api_35
adb devices
```

On macOS or Linux, use the same package identifiers with `$ANDROID_SDK_ROOT/cmdline-tools/latest/bin/sdkmanager`, `$ANDROID_SDK_ROOT/cmdline-tools/latest/bin/avdmanager`, and `$ANDROID_SDK_ROOT/emulator/emulator`.

## 4. Fetch dependencies and start the mock

From the repository root:

```powershell
flutter pub get
python -m venv backend/mock/.venv
.\backend\mock\.venv\Scripts\Activate.ps1
python -m pip install --upgrade pip
python -m pip install -r backend/mock/requirements.txt
Push-Location backend/mock
python -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

Keep the mock terminal open. In a second terminal, confirm it is live:

```powershell
Invoke-RestMethod http://127.0.0.1:8000/health
```

On macOS/Linux, activate with `source backend/mock/.venv/bin/activate` and use the same `python -m uvicorn` command from `backend/mock`.

The mock is a contract fixture only. It returns deterministic recognition, packaging-template, and station data; it does not execute CV/ML models.

## 5. Run the Android dev flavor

With an emulator running, execute this from the repository root:

```powershell
flutter run --flavor dev --dart-define=FLAVOR=dev --dart-define=API_BASE_URL=http://10.0.2.2:8000 --dart-define=ENABLE_FIREBASE=false
```

`10.0.2.2` reaches the host mock only from the standard Android emulator. For a physical phone, replace it with the development machine's reachable LAN IP and ensure the firewall permits port 8000.

The development mode intentionally selects working Firebase fakes, so no Firebase project is required for this first boot. Firebase setup is optional and described in `README.md`; no Firebase configuration has been device-tested in this repository.

## 6. Perform the first scan procedure

1. Start the app and accept the camera permission prompt.
2. Use a **physical Android device** with a real rear camera for a meaningful scan; an emulator may only demonstrate UI behavior.
3. From the Scanner tab, centre a package expiry panel in the overlay and press **Capture 7 frames**.
4. Review the confidence, validation explanation, and proposed expiry. If confirmation is requested, select the corrected date and save it.
5. Confirm the item appears in Inventory. If reminders are enabled, inspect it in Reminders; do not claim reboot persistence until `docs/MANUAL-TEST-PLAN.md` is completed.
6. A weak local result may escalate to the mock cloud endpoint in the default balanced mode. A mock response is only a contract demonstration, not a recovered real expiry.

Record the device model, Android version, camera result, and any failure in `docs/BACKLOG.md` or the appropriate manual test record. This repository currently has no recorded successful camera/ML Kit scan on hardware.

## 7. Build and verify

Run the required check set before a handoff:

```powershell
dart format .
flutter analyze
flutter test
Push-Location backend/mock
python -m unittest discover -s tests -v
Pop-Location
```

Build the known dev artifact with:

```powershell
flutter build apk --debug --flavor dev --dart-define=FLAVOR=dev --dart-define=API_BASE_URL=http://10.0.2.2:8000 --dart-define=ENABLE_FIREBASE=false
```

The verified artifact is `build/app/outputs/flutter-apk/app-dev-debug.apk`. Run the Android integration test only with an emulator/device attached:

```powershell
flutter test integration_test/scan_flow_test.dart
```

## Troubleshooting

| Symptom | Check / repair |
| --- | --- |
| `flutter pub get` rejects the SDK | Run `flutter --version`; use Flutter 3.38.4/Dart 3.10.3 or another Flutter carrying Dart 3.10.3+. |
| Gradle cannot find Java | Set `JAVA_HOME` to JDK 17 and run `flutter config --jdk-dir="$env:JAVA_HOME"` (or the shell equivalent). |
| D8/Kotlin build failure or 512 MB heap | Keep `android/gradle.properties` UTF-8 without a BOM. It intentionally sets `-Xmx4G`, two workers, and disables Kotlin incremental compilation. |
| Offline Gradle configuration fails | Temporarily allow network access for a clean dependency resolution. `flutter_timezone` 5.1.0 pulls legacy AGP artifacts; inspect proxy/offline flags before deleting a specific bad cache entry. |
| Mock is unreachable from an emulator | Use `http://10.0.2.2:8000`, start Uvicorn on `0.0.0.0`, and check the host firewall. |
| Camera preview fails | Use a physical Android device and grant camera permission. The camera/ML Kit code has not been hardware-tested here. |
| Google Sign-In/Firebase fails | Leave `ENABLE_FIREBASE=false` for dev, or provide a real Firebase configuration and Android SHA fingerprints. The resolved `google_sign_in` is v6.3.0; do not change it to v7 without the migration in ADR 0016. |
| Integration test cannot run | Boot an Android emulator or attach a device. The current test has never executed on Android in this repository. |
| iOS build is needed | Use a macOS/Xcode workstation and establish a separate iOS validation baseline. The iOS project exists but has not been built or tested in this repository. |