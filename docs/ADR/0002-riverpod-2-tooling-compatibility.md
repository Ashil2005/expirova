# ADR 0002: Riverpod 2 compatible generator toolchain

- Status: Accepted
- Date: 2026-07-31

## Context

The project requires Riverpod 2 with `riverpod_generator`. The locally installed Flutter 3.27.4 SDK pins `meta` 1.17.0 and provides Dart 3.10.3. Current Riverpod 3 generator releases and newer build runner releases require a newer SDK or incompatible analyzer versions.

## Decision

Use the newest mutually resolvable Riverpod 2 line: `flutter_riverpod` 2.6.1, `riverpod_annotation` 2.6.1, and `riverpod_generator` 2.6.5. Pin `build_runner` to the solver-recommended 2.5.4 line.

## Consequences

Provider generation works on the supplied stable SDK and remains compliant with the required Riverpod major version. Build runner reports that its analyzer language version is one minor version behind Dart; generated output is valid, but the team should reevaluate the dependency graph after upgrading Flutter and before moving to Riverpod 3.

## Correction - Phase 9 (2026-07-31)

The original context incorrectly attributed this choice to a locally installed Flutter 3.27.4 SDK. The verified local SDK is Flutter 3.38.4 with Dart 3.10.3; Flutter 3.27.x cannot supply the Dart `^3.10.3` required by this repository. The directory name, not the installed SDK, contained `3.27.4`.

The Riverpod 2 baseline remains in force because no migration has been approved, not because Flutter 3.38.4 forbids Riverpod 3. The bounded experiment recorded in ADR 0017 found a real current-generator conflict: `riverpod_generator` 3.0.3 requires analyzer `<9`, while `drift_dev` 2.34.5 requires analyzer `^13`. That evidence supersedes the false SDK attribution and must be used for future decisions.
