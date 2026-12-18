# Verified Environment

## Known working build

The `devDebug` Android APK was built successfully on 2026-07-31 with:

```powershell
flutter build apk --debug --flavor dev --dart-define=FLAVOR=dev --dart-define=API_BASE_URL=http://10.0.2.2:8000 --dart-define=ENABLE_FIREBASE=false
```

Artifact: `build/app/outputs/flutter-apk/app-dev-debug.apk` (246,572,929 bytes at build time).

## Version matrix

| Tool | Verified version or location |
| --- | --- |
| Flutter | 3.38.4 stable |
| Dart | 3.10.3 |
| JDK | Eclipse Temurin 17.0.15+6 at `C:\Program Files\Eclipse Adoptium\jdk-17.0.15.6-hotspot` |
| Gradle wrapper | 8.14 (SHA-256 verified in `android/gradle/wrapper/gradle-wrapper.properties`) |
| Android Gradle Plugin | 8.11.1 |
| Kotlin Gradle Plugin | 2.2.20 |
| Google Services Gradle plugin | 4.5.0 |
| Android SDK | 35.0.1; platform android-36; build-tools 35.0.1 |
| Android NDK | 28.2.13676358 |
| Python | Python 3.12.10 |
| `google_sign_in` | 6.3.0 (the existing v6 API is correct) |
| `flutter_timezone` | 5.1.0, exact-pinned because its Android module currently resolves legacy AGP artifacts |

## Build diagnosis and repair

The previous APK attempts did not establish a source-level build failure. This machine had a stale `JAVA_HOME` pointing to `jdk-17.0.15.0-hotspot`, which no longer existed; Flutter itself was configured to use the valid 17.0.15.6 installation. The user-level `JAVA_HOME` was corrected during this verification.

The first line of `android/gradle.properties` had a UTF-8 byte-order mark, so Gradle did not recognize `org.gradle.jvmargs` and used its 512 MB default heap. The file is now UTF-8 without a BOM, and a direct Gradle check confirmed `-Xmx4G`. Kotlin incremental compilation is disabled because Android plugin sources under the C: Pub cache and this repository on A: triggered a Kotlin `different roots` cache failure. Worker parallelism is capped at two to keep D8 memory use bounded.

`flutter_timezone` 5.1.0 declares a legacy AGP 7.3.0 buildscript dependency. Its missing artifacts made an offline configuration check fail; a one-time online Gradle resolution completed successfully, after which the clean APK build passed. This is not a claim that the plugin is modern; it is an identified compatibility risk.

The Flutter directory name still contains `flutter_windows_3.27.4-stable`, but `flutter doctor -v` proves that its installed SDK contents are Flutter 3.38.4. Do not infer the SDK version from the directory name.

Note (2026-12): repo moved to D:\fluter\Expriova (cross-drive separation from the C: Pub cache remains, so `kotlin.incremental=false` stays in place).

## Full `flutter doctor -v` output

```text
[√] Flutter (Channel stable, 3.38.4, on Microsoft Windows [Version 10.0.26200.8875], locale en-IN) [501ms]
    • Flutter version 3.38.4 on channel stable at C:\Users\ashil\Downloads\flutter_windows_3.27.4-stable\flutter
    • Upstream repository https://github.com/flutter/flutter.git
    • Framework revision 66dd93f9a2 (8 months ago), 2025-12-03 14:56:10 -0800
    • Engine revision a5cb96369e
    • Dart version 3.10.3
    • DevTools version 2.51.1
    • Feature flags: enable-web, enable-linux-desktop, enable-macos-desktop, enable-windows-desktop, enable-android, enable-ios, cli-animations, enable-native-assets, omit-legacy-version-file, enable-lldb-debugging

[√] Windows Version (Windows 11 or higher, 25H2, 2009) [1,253ms]

[√] Android toolchain - develop for Android devices (Android SDK version 35.0.1) [4.2s]
    • Android SDK at C:\Users\ashil\AppData\Local\Android\sdk
    • Emulator version 35.3.11.0 (build_id 12836668) (CL:N/A)
    • Platform android-36, build-tools 35.0.1
    • Java binary at: C:\Program Files\Eclipse Adoptium\jdk-17.0.15.6-hotspot\bin\java
      This JDK is specified in your Flutter configuration.
      To change the current JDK, run: `flutter config --jdk-dir="path/to/jdk"`.
    • Java version OpenJDK Runtime Environment Temurin-17.0.15+6 (build 17.0.15+6)
    • All Android licenses accepted.

[√] Chrome - develop for the web [27ms]
    • Chrome at C:\Program Files\Google\Chrome\Application\chrome.exe

[X] Visual Studio - develop Windows apps [24ms]
    X Visual Studio not installed; this is necessary to develop Windows apps.
      Download at https://visualstudio.microsoft.com/downloads/.
      Please install the "Desktop development with C++" workload, including all of its default components

[√] Connected device (3 available) [347ms]
    • Windows (desktop) • windows • windows-x64    • Microsoft Windows [Version 10.0.26200.8875]
    • Chrome (web)      • chrome  • web-javascript • Google Chrome 150.0.7871.129
    • Edge (web)        • edge    • web-javascript • Microsoft Edge 150.0.4078.65

[√] Network resources [1,013ms]
    • All expected network resources are available.

! Doctor found issues in 1 category.
```
## Phase 9 APK size verification

**Measured on 2026-07-31.** The previous universal debug artifact was `246,572,929` bytes (`235.15 MiB`). The following artifacts were built from the `dev` flavor with `FLAVOR=dev`, `API_BASE_URL=http://10.0.2.2:8000`, and `ENABLE_FIREBASE=false`:

| Artifact | Command shape | Exact bytes | MiB | Verification status |
| --- | --- | ---: | ---: | --- |
| Universal debug (before split guidance) | `--debug` | 246,572,929 | 235.15 | Built in Phase 8 |
| Arm64 debug | `--debug --split-per-abi --target-platform android-arm64` | 120,706,821 | 115.11 | Built and debug-signed |
| Universal release | `--release` | 111,843,510 | 106.66 | Built; unsigned |
| Arm64 release | `--release --split-per-abi --target-platform android-arm64` | 43,520,803 | 41.50 | Built; unsigned |

The arm64-only debug artifact is `115.11 MiB` (51.05% smaller than the original universal debug APK). The arm64 release file is the honest **target-device delivery artifact size** for a modern arm64 Android phone: `41.50 MiB`, an 82.35% reduction from the old universal debug APK. Physical-device installed-storage usage has **not** been measured, so this repository does not claim a more precise installed footprint. The checked arm64 release is intentionally unsigned (`apksigner verify` reports no signature); install the debug arm64 artifact for a demo or sign a release APK locally with an uncommitted keystore.

Use a split build for a USB-connected physical phone (pair with `adb reverse tcp:8000 tcp:8000`, re-run after every USB replug; LAN IP + firewall does not work here, and `10.0.2.2` is emulator-only). This SDK accepts the following arm64-only command:

```powershell
flutter build apk --release --split-per-abi --target-platform android-arm64 --flavor dev --dart-define=FLAVOR=dev --dart-define=API_BASE_URL=http://127.0.0.1:8000 --dart-define=ENABLE_FIREBASE=false
```

The produced path is `build/app/outputs/flutter-apk/app-arm64-v8a-dev-release.apk`. Use `--debug` in the same command when a locally signed, directly installable student-demo build is required. For live development on a physical phone, run `adb reverse tcp:8000 tcp:8000` and `flutter run --flavor dev --dart-define=FLAVOR=dev --dart-define=API_BASE_URL=http://127.0.0.1:8000 --dart-define=ENABLE_FIREBASE=false`. The `dev` Android manifest alone permits cleartext HTTP for local development; `staging` and `prod` do not opt into that exception.

### ML Kit packaging result

`google_mlkit_text_recognition` resolves to `0.16.0`. Its Android Gradle file declares only `com.google.mlkit:text-recognition:16.0.1` as an `implementation`; Chinese, Devanagari, Japanese, and Korean recognizers are `compileOnly`. Expiro creates `TextRecognizer(script: TextRecognitionScript.latin)` only, so the app is genuinely Latin-only and does not package those four script models.

The plugin's Kotlin wrapper still contains branches referencing the optional script classes. Release R8 therefore failed before Phase 9 with exactly those eight missing classes. `android/app/proguard-rules.pro` contains the Android Gradle Plugin-generated `-dontwarn` rules for only those optional branches. A future change to a non-Latin script must add the matching ML Kit dependency and remove the relevant suppression; otherwise that script would fail at runtime. The remaining debug bulk is expected: `kernel_blob.bin` (`75.96 MiB`) and the Vulkan validation layer (`14.55 MiB`) are debug-only, while universal release packages all three ABI native libraries.