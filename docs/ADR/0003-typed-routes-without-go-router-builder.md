# ADR 0003: Typed route descriptors without go_router_builder

- Status: Accepted
- Date: 2026-07-31

## Context

`go_router_builder` 4.4.0 requires analyzer 8 or newer, while the compatible Riverpod 2 generator toolchain uses analyzer 7. This makes the two code generators unsatisfiable together on the current Flutter SDK.

## Decision

Use `go_router` for routing and define one immutable Dart route descriptor per route. Feature code navigates through typed objects such as `ScannerRoute` and `InventoryRoute`, while raw paths are centralized in the router layer.

## Consequences

Route arguments and navigation operations remain typed without an incompatible builder. New routes must add a descriptor and register it in `AppRouter`; this is deliberately small and reviewable for the student team.

## Correction - Phase 9 (2026-07-31)

The original context must not be read as evidence that Flutter 3.27.4 is installed or that Flutter 3.38.4 itself prevents `go_router_builder`. The verified SDK is Flutter 3.38.4 with Dart 3.10.3. The historical analyzer conflict came from the selected Riverpod 2 generator graph, not from the false SDK version attribution.

ADR 0017's bounded combined experiment stopped at the `riverpod_generator` 3.0.3 versus `drift_dev` 2.34.5 analyzer conflict before it could independently prove or disprove `go_router_builder` 4.4.0 compatibility. Hand-written descriptors remain the production baseline until the team schedules a complete route migration; generated typed routes are optional, not permanently prohibited by Flutter 3.38.4.
