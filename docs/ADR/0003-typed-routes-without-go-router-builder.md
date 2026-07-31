# ADR 0003: Typed route descriptors without go_router_builder

- Status: Accepted
- Date: 2026-07-31

## Context

`go_router_builder` 4.4.0 requires analyzer 8 or newer, while the compatible Riverpod 2 generator toolchain uses analyzer 7. This makes the two code generators unsatisfiable together on the current Flutter SDK.

## Decision

Use `go_router` for routing and define one immutable Dart route descriptor per route. Feature code navigates through typed objects such as `ScannerRoute` and `InventoryRoute`, while raw paths are centralized in the router layer.

## Consequences

Route arguments and navigation operations remain typed without an incompatible builder. New routes must add a descriptor and register it in `AppRouter`; this is deliberately small and reviewable for the student team.