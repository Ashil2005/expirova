# ADR 0017: Bounded modern toolchain experiment result

- Status: Recorded - no production migration
- Date: 2026-07-31

## Context

ADRs 0002, 0003, and 0006 incorrectly cited Flutter 3.27.4 as the installed SDK that forced Riverpod 2, hand-written routes, and raw-SQL Drift. The verified SDK is Flutter 3.38.4 with Dart 3.10.3. This ADR records a disposable experiment, not a production dependency change.

To retain unique ADR numbers, the earlier Android build stabilization record was renumbered from ADR 0017 to ADR 0018 in this same correction pass. No Android decision content changed.

## Experiment setup

A scratch branch named `experiment/modern-toolchain` was created from `main`, then deleted after the run. The experiment changed only the scratch branch and added one trivial annotated provider at `tool/modern_toolchain_probe.dart`. The branch was cleaned, `main` was checked out, and the branch was deleted before this ADR was written.

Package versions were checked against public pub.dev metadata on 2026-07-31 and pinned for the solver run:

| Package | Attempted version |
| --- | --- |
| `flutter_riverpod` | 3.4.2 |
| `riverpod_annotation` | 3.0.3 (latest 3.x) |
| `riverpod_generator` | 3.0.3 (latest 3.x) |
| `drift` | 2.34.3 |
| `drift_dev` | 2.34.5 |
| `go_router` | 17.3.0 |
| `go_router_builder` | 4.4.0 |
| `build_runner` | 2.16.0 |

The command executed was `flutter pub get`. A `dart run build_runner build` probe was intentionally not run because package resolution failed, so no generated output exists from the experiment.

## Raw solver output

```text
Resolving dependencies...
flutter.bat : Because riverpod_generator >=3.0.0 <4.0.1 depends on analyzer >=7.0.0 <9.0.0 and drift_dev >=2.34.1+1
  depends on analyzer ^13.0.0, riverpod_generator >=3.0.0 <4.0.1 is incompatible with drift_dev >=2.34.1+1.

So, because expiro depends on both drift_dev 2.34.5 and riverpod_generator 3.0.3, version solving failed.
Failed to update packages.

[exit code: 1]
```

## Result

The requested combined current stack does **not** resolve on the verified Flutter 3.38.4/Dart 3.10.3 environment. The decisive blocker is an incompatible analyzer range between Riverpod generator 3 and current Drift dev. The solver stopped before independently evaluating `go_router_builder`, so this experiment does not claim that the route builder itself is incompatible.

## Consequences

- Keep the existing Riverpod 2, hand-written route descriptor, and runtime-only Drift baseline in `main` for now.
- Treat those choices as a current package-generator compatibility decision, not as a permanent Flutter 3.27.4 restriction.
- A future experiment may evaluate Riverpod generator 4 with its matching annotation/runtime line, a compatible Drift dev release, or a staged migration that does not co-locate all generators. It must preserve the schema guard and v1 migration test before any code migration is approved.
- Do not alter the production dependency graph based on this evidence alone.