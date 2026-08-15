# Phase 9 Implementation Plan

## Objective

Correct the toolchain record, prepare the Flutter app for a real-phone demo, and add a real classical-CV plus OCR backend while preserving the existing mobile API contract.

## Execution order

1. Correct ADR attribution and run an isolated, disposable modern-toolchain solver/generator experiment.
2. Update canonical agent rules from the experiment evidence and commit Task A.
3. Audit APK composition and permission APIs, then implement diagnostics, permission-safe UX, device smoke documentation, and size-build guidance.
4. Validate Flutter, mock, and service checks; record APK measurements and commit Task B.
5. Create the separately runnable `backend/service` FastAPI implementation with composable preprocessing, fusion, heuristic localization, PaddleOCR boundary, API contract tests, CLI runner, and metrics.
6. Validate the service without downloading OCR models in CI, preserve `backend/mock`, and commit Task C.
7. Add the offline labelling schema, manifest builder, local annotator, and data-collection guide.
8. Re-run all quality gates, update state/roadmap honestly, and commit Task D.

## Guardrails

- Do not migrate the Flutter production dependency graph; the toolchain branch is evidence-only and will be deleted.
- Keep `backend/mock` intact for offline development and keep `openapi.yaml` backward compatible.
- Treat all camera, ML Kit, notification, and Firebase claims as unverified until exercised on a real device.
- Pin only package versions verified from PyPI or pub.dev, and document any unverified optional model path instead of guessing.
## Completion record

- **Task A:** Corrected the false Flutter 3.27.4 attribution, ran and deleted the bounded modern-toolchain experiment branch, and updated ADRs/canonical instructions from the solver evidence.
- **Task B:** Added permission-safe scanner/reminder behavior, diagnostics, physical-device smoke steps, cleartext dev configuration, and verified split APK artifacts.
- **Task C:** Added `backend/service` with real classical CV, burst fusion, heuristic regions, PaddleOCR, CLI evaluation tooling, and a real synthetic PaddleOCR smoke result; `backend/mock` and `openapi.yaml` remain intact.
- **Task D:** Added the dataset JSON Schema/example, offline labelling helper, SKU-disjoint manifest builder, collection protocol, and tests.
- **Final gate:** `dart format .`, `flutter analyze`, and 131 Flutter tests passed; mock (2), service (24), and dataset (3) tests passed after the documentation pass.