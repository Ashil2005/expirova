# Expiro Implementation Plan

## Phase 1 — Foundation
- Create the Flutter application structure, strict analysis rules, flavor configuration, dependency injection, typed routing, and Material 3 theme.
- Establish feature-first Clean Architecture folders and compile-safe placeholders for every required module.

## Phase 2 — Core Domain
- Implement immutable domain models, the pure-Dart `DateValidationEngine`, and an exhaustive focused test suite.

## Phase 3 — Data and Sync
- Add Drift persistence, Dio networking/offline queue, repository implementations, and replaceable Firebase adapters.

## Phase 4 — Scanning and Recognition
- Implement camera capture, barcode context, on-device/cloud recognition services, and confidence-aware strategy selection.

## Phase 5 — Product Features
- Build inventory, reminders, IoT, feedback, settings, accessibility, and connected Material 3 screens.

## Phase 6 — Supporting Components
- Deliver the OpenAPI contract, runnable FastAPI mock server, and ESP32-S3 scan-station firmware skeleton.

## Phase 7 — Quality and Handover
- Complete tests, CI, developer scripts, ADRs, evaluation/team documentation, formatting, analysis, and final verification.
