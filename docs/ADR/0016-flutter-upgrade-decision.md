# ADR 0016: Defer the Flutter and generator modernization until a hardware-tested baseline exists

- Status: Accepted — defer execution
- Date: 2026-07-31

## Context

ADRs 0002, 0003, 0006, and 0010 were written against the supplied Flutter 3.27.4 constraint. They deliberately selected Riverpod 2, hand-written route descriptors, runtime-only Drift, and `flutter_local_notifications` 19.5.0 because the older generator and SDK graph could not resolve newer alternatives together.

That historical premise no longer matches the SDK installed on this workstation. `flutter --version` on 2026-07-31 reported Flutter 3.38.4, Dart 3.10.3, stable channel. The directory is still named `flutter_windows_3.27.4-stable`, so directory names must not be used as evidence of a toolchain version. The official Flutter Windows release manifest identifies Flutter 3.44.8 with Dart 3.12.2 as the stable release on the date of this decision: <https://storage.googleapis.com/flutter_infra_release/releases/releases_windows.json>.

No SDK, package declaration, or lockfile is changed by this ADR. It is an analysis and handover decision only.

## Current compatibility pins

| Area | Resolved version | Historical ADR | Reason for the pin |
| --- | --- | --- | --- |
| Flutter / Dart on this workstation | 3.38.4 / 3.10.3 | 0002, 0003, 0006, 0010 | Installed reality; older ADR text refers to supplied 3.27.4. |
| Riverpod runtime | `flutter_riverpod` 2.6.1 | 0002 | Kept with the compatible generator line. |
| Riverpod code generation | `riverpod_annotation` 2.6.1, `riverpod_generator` 2.6.5, `build_runner` 2.5.4 | 0002 | Avoided the Build/analyzer transition required by Riverpod 3. |
| Routing | `go_router` 17.3.0; no `go_router_builder` | 0003 | Avoided the analyzer conflict with the Riverpod 2 generator graph. |
| Persistence | `drift` 2.34.3; no `drift_dev` | 0006 | Uses supported runtime APIs and hand-written SQL instead of incompatible code generation. |
| Reminders | `flutter_local_notifications` 19.5.0 | 0010 | Chosen before the local SDK was confirmed to be 3.38.4. |
| Sign-in | `google_sign_in` 6.3.0 | Not an ADR | Preserves the implemented v6 `GoogleSignIn().signIn()` gateway API. |
| ML Kit | barcode 0.15.0, text recognition 0.16.0 | Not an ADR | Native camera paths have not yet had hardware smoke tests. |

A read-only `flutter pub outdated --json` report on the installed SDK found the following possible migration targets: Riverpod runtime 3.1.0 (latest 3.4.2), Riverpod annotation 4.0.0 (latest 4.0.6), Riverpod generator 4.0.0+1 (latest 4.0.8), notifications 22.2.0, and Google Sign-In 7.2.0. These are solver observations, not approved upgrades.

## What a current-stable upgrade can unlock

The target is Flutter 3.44.8 / Dart 3.12.2 or the then-current stable release selected at execution time. The SDK change alone unlocks nothing safely; the following work must be planned as one compatibility migration.

- **Riverpod 3 plus generator:** aligns current runtime and generator lines, removes the retained Riverpod 2 toolchain ceiling, and requires regeneration plus provider API review.
- **`go_router_builder`:** makes generated typed route classes practical once its analyzer requirement can coexist with the upgraded generator graph. It can replace the hand-written descriptors only after route API parity is tested.
- **`drift_dev`:** enables typed table declarations, generated companions, and generated migration scaffolding. This is valuable because local SQLite is the source of truth, but it is a rewrite of a deliberately guarded raw-SQL implementation, not a drop-in dependency addition.
- **Newer native plugin lines:** permits a deliberate review of notifications, Google Sign-In, Firebase, and ML Kit packages against current Android/iOS toolchains. `google_sign_in` 7 is known to break the current v6 gateway API.
- **Current Android tooling:** permits a supported review of compile SDK, AGP, Kotlin, Gradle, and native transitive dependencies after the Flutter SDK baseline is upgraded.

## Concrete migration cost and breakage

Estimates include implementation, tests, and one Android regression pass. They are planning estimates for one developer with a device available, not completed work.

| Scope | Estimate | Files / modules affected | Expected breakage and acceptance evidence |
| --- | --- | --- | --- |
| Toolchain and CI | 1–2 days | `pubspec.yaml`, `pubspec.lock`, `android/`, `.github/workflows/ci.yaml`, `docs/ENVIRONMENT.md` | Dart/Flutter constraints, Gradle compatibility, and lock resolution change. A clean dev APK and CI build are required. |
| Core DI and providers | 2–3 days | `lib/core/di/`, generated `*.g.dart`, feature providers | Riverpod 3 API/generator changes may invalidate annotations, provider overrides, and generated output. Run all unit and widget tests. |
| Typed routing | 2 days | `lib/core/router/`, `lib/core/router/routes/`, navigation call sites and route tests | Generated routes replace descriptor constructors; path and parameter behavior must be identical in widget and integration tests. |
| Database modernization | 3–5 days | `lib/core/database/`, all Drift local data sources, database tests | Raw SQL APIs and the schema-contract test are replaced by typed tables and generated migrations. A v1 and a production-snapshot migration must preserve rows. |
| Authentication | 1–2 days | `lib/features/auth/data/gateways/firebase_authentication_gateway.dart`, auth tests | Google Sign-In 7 removes the v6 object/session API used now; implement and test its actual platform API before enabling it. |
| Scanner and recognition | 1–2 days | scanner/recognition adapters, Android/iOS native configs | ML Kit/native camera transitive changes need a physical-device barcode, camera, and OCR smoke test. |
| Reminders | 1–2 days | reminder scheduler, Android manifest/Gradle, manual plan | Notification APIs and receiver requirements may change; execute the reboot test in `docs/MANUAL-TEST-PLAN.md`. |
| Inventory, feedback, IoT, settings, accessibility | 1–2 days | feature presentation/data layers and regression tests | No planned architectural rewrite, but provider and persistence boundary changes require end-to-end regression. |
| Validation | 0.5 day | `lib/features/validation/`, tests | Pure Dart logic should not need API changes; run its full unit suite to prove that isolation. |

## Decision

Do **not** execute a Flutter upgrade during stabilization or before a real-device baseline exists. Keep the present, proven build toolchain for the capstone's immediate development work. Treat Flutter 3.44.8 and the dependency changes above as a separately scoped modernization branch after the backend and hardware work have an owner.

This decision also keeps ADRs 0002, 0003, 0006, and 0010 in force today. Their historical Flutter 3.27.4 statements must be read as the reason the architecture was selected, not as a claim about the installed 3.38.4 SDK.

## Go / no-go criteria

Start a modernization branch only when all criteria are true:

1. `main` is clean, the dev APK builds from a fresh cache, and `flutter analyze`, `flutter test`, and backend mock tests pass.
2. A real Android device has completed camera/ML Kit, scan-flow integration, and reboot-reminder smoke tests against the pre-upgrade baseline.
3. The team can dedicate at least 8–14 developer days plus device regression time without delaying the CV evaluation milestone.
4. A trial branch resolves all intended package versions with `flutter pub get`, has regenerated source reviewed, and passes the v1 database migration test.
5. The branch produces dev, staging, and prod APKs and the Android CI build before it replaces the baseline.

Do not start if the capstone is within four weeks of a deliverable, no physical Android device is available, or the recognition backend is still changing its contract daily.

## Rollback plan

1. Create a signed-off baseline tag and retain the current Flutter 3.38.4 archive/checksum, `pubspec.lock`, Android wrapper, and `docs/ENVIRONMENT.md` before changing anything.
2. Perform the work on a dedicated branch; never mix it with recognition-model or database-feature work.
3. If dependency solving, generated migrations, or device smoke tests fail, restore the lockfile and Android files, return Flutter to 3.38.4, and merge only the unrelated work.
4. Keep the raw-SQL schema guard and v1 migration test until generated Drift migrations have independently proven equivalent row preservation.