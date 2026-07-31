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