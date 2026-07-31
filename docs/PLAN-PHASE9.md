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