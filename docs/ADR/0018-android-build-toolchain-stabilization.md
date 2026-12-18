# ADR 0018: Stabilize the Android build toolchain

- Status: Accepted`n- Number correction: Renumbered from 0017 on 2026-07-31 so ADR 0017 can record the requested bounded toolchain experiment.
- Date: 2026-07-31

## Context

The first local APK attempts stalled before producing an artifact. Investigation found a stale `JAVA_HOME`, a byte-order mark that caused Gradle to ignore the intended heap setting, uncached nested Android plugin artifacts from `flutter_timezone`, and Kotlin incremental-cache failures when sources span the A: repository drive and C: Pub cache.

## Decision

Keep the Flutter 3.38.4 template-compatible Android tuple: Gradle 8.14, Android Gradle Plugin 8.11.1, Kotlin Gradle Plugin 2.2.20, and JDK 17. Enforce JDK 17 in `settings.gradle.kts`, checksum the Gradle wrapper distribution, and keep Gradle properties UTF-8 without a byte-order mark. Use a 4 GB Gradle heap, no parallel project execution, at most two workers, and disabled Kotlin incremental compilation until the cross-drive Kotlin cache issue is no longer reproducible.

Pin `flutter_timezone` to 5.1.0. Its Android module declares AGP 7.3.0 and Kotlin 1.7.10 in a nested buildscript; the first online build must download those legacy artifacts even though the root app uses the current pinned tuple.

## Consequences

A clean dev debug APK now builds on the verified environment. The project retains a known plugin/toolchain risk: future timezone-plugin, Kotlin, or Flutter upgrades must rerun the APK build from a clean state and revisit the incremental-cache workaround. The pin does not make the plugin's nested legacy buildscript ideal; it makes the currently verified behavior reproducible.

Note (2026-12): repo moved to D:\fluter\Expriova. Cross-drive separation with the C: Pub cache remains, so `kotlin.incremental=false` is still kept.