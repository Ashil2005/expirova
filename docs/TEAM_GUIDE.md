# Team Guide

## Ownership

Assign a primary owner to each module. Reviewers should come from a different ownership lane so cross-feature boundaries remain visible.

| Developer | Primary ownership | Secondary review |
| --- | --- | --- |
| A — Mobile experience | `scanner`, `auth`, `settings`, `accessibility`, Material 3 shell | inventory and reminders |
| B — Recognition and research | `validation`, `recognition`, packaging templates, accuracy harness | scanner UX and backend contract |
| C — Offline platform | `core`, Drift, Dio queue, `inventory`, `reminders`, `feedback`, Firebase adapters | every repository interface |
| D — Platform integration | FastAPI pipeline, `openapi.yaml`, `iot`, ESP32-S3 firmware, CI, evaluation dataset | release and privacy review |

A module owner owns its public domain interfaces, tests, ADR proposals, and documentation. Another team member must approve changes to `core`, `openapi.yaml`, `DateValidationEngine`, and any database migration.

## Branch and review rules

- Keep a short-lived branch per backlog item; use conventional commits.
- Make all domain changes with a unit test before wiring presentation.
- Run `dart format .`, `flutter analyze`, and focused tests before opening a review.
- Do not mutate generated code, commit secrets, or introduce deferred work without a corresponding `docs/BACKLOG.md` entry.
- Amend `openapi.yaml` before changing a backend endpoint or firmware payload.

## Twelve-week dependency-ordered backlog

| Week | Deliverable | Primary | Depends on |
| --- | --- | --- | --- |
| 1 | Confirm product scope, flavors, CI baseline, and OpenAPI ownership | A + D | repository foundation |
| 2 | Curate 40+ real date strings; freeze validation acceptance cases | B | Week 1 |
| 3 | Build packaging-template seed set and barcode capture evidence schema | B + D | Week 2 |
| 4 | Harden Drift migrations, queue replay, and inventory sorting | C | Week 1 |
| 5 | Tune camera guidance, burst quality thresholds, and confirmation UX | A + B | Weeks 2-3 |
| 6 | Implement production FastAPI detector/enhancer/OCR adapters behind contract | D | Weeks 2-3 |
| 7 | Connect on-device ML Kit and cloud response telemetry to the same validation report | B + A | Weeks 5-6 |
| 8 | Add Firebase project configuration, authenticated sync policy, and FCM device checks | C + A | Week 4 |
| 9 | Bring up one OV5640 station, measure LED thermal behavior, and validate JPEG uploads | D | Week 6 |
| 10 | Collect the evaluation dataset and label EXP/MFG/LOT ground truth | B + D | Weeks 3 and 9 |
| 11 | Run ablations, calibrate thresholds, improve accessibility, and fix integration defects | All | Weeks 7-10 |
| 12 | Freeze evidence, rehearse demo, tag release candidate, and write capstone results | All | Week 11 |

## Definition of done

A backlog item is complete only when its owner has:

1. Kept domain logic pure and returned a typed `Result` across external boundaries.
2. Added or updated focused tests and verified the relevant command locally.
3. Updated the API contract, ADR, or evaluation plan when behavior crosses a component boundary.
4. Verified the mobile app works with a real adapter or an explicitly named `Fake*` implementation.
5. Obtained review from the dependency owner when the change touches their module.

## Weekly rituals

- **Monday:** triage unclear samples, blocked hardware, and contract changes.
- **Midweek:** run a 30-minute integration smoke test against the mock or staging backend.
- **Friday:** record validation accuracy, queue failures, and station observations; turn discoveries into backlog items or ADRs.

## Escalation paths

- A date interpretation disagreement belongs to B; preserve the raw OCR and validation breakdown before changing a parser.
- A synchronization or privacy issue belongs to C; never work around it in a widget.
- A backend or station contract issue belongs to D; revise `openapi.yaml` before adapter patches land.
- A usability or accessibility regression belongs to A; test with one-handed operation and screen-reader output before sign-off.
