# ADR 0002: Riverpod 2 compatible generator toolchain

- Status: Accepted
- Date: 2026-07-31

## Context

The project requires Riverpod 2 with `riverpod_generator`. The locally installed Flutter 3.27.4 SDK pins `meta` 1.17.0 and provides Dart 3.10.3. Current Riverpod 3 generator releases and newer build runner releases require a newer SDK or incompatible analyzer versions.

## Decision

Use the newest mutually resolvable Riverpod 2 line: `flutter_riverpod` 2.6.1, `riverpod_annotation` 2.6.1, and `riverpod_generator` 2.6.5. Pin `build_runner` to the solver-recommended 2.5.4 line.

## Consequences

Provider generation works on the supplied stable SDK and remains compliant with the required Riverpod major version. Build runner reports that its analyzer language version is one minor version behind Dart; generated output is valid, but the team should reevaluate the dependency graph after upgrading Flutter and before moving to Riverpod 3.