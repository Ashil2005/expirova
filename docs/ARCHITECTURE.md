# Architecture

## Intent

Expiro is designed for a student team to change one feature without creating hidden coupling elsewhere. The mobile app uses a feature-first Clean Architecture layout. Domain code is pure Dart and has no Flutter, plugin, database, or HTTP imports.

```mermaid
flowchart LR
  Camera["Camera burst"] --> Scanner["scanner presentation"]
  Scanner --> Workflow["ScannerRecognitionWorkflow"]
  Workflow --> Template["Barcode packaging template"]
  Workflow --> Router["ExpiryRecognitionService"]
  Router --> Local["ML Kit fast path"]
  Router --> Cloud["FastAPI heavy path"]
  Local --> Validator["DateValidationEngine"]
  Cloud --> Validator
  Validator --> Confirm["Confidence-aware confirmation"]
  Confirm --> Inventory["Drift inventory authority"]
  Confirm --> Feedback["Anonymized feedback queue"]
  Inventory --> Reminder["Timezone reminders"]
  Inventory --> Sync["Optional Firestore replica"]
  Station["ESP32-S3 station"] --> Contract["OpenAPI contract"]
  Contract --> Cloud
```

## Directory layout

```text
lib/
  core/                 Cross-cutting Result, Failure, database, DI, networking, theme
  app/                  Root application composition and navigation shell
  features/<feature>/
    domain/             Pure Dart entities, repository contracts, policies
    data/               Drift, Dio, Firebase, ML Kit, and fake adapter implementations
    presentation/       Riverpod providers, screens, controllers, and widgets
```

The feature modules are `auth`, `scanner`, `recognition`, `validation`, `inventory`, `reminders`, `iot`, `feedback`, `settings`, and `accessibility`.

## Dependency rules

| Layer | May depend on | Must not depend on |
| --- | --- | --- |
| Domain | Dart SDK and sibling domain files | Flutter, Riverpod, Dio, Drift, Firebase, ML Kit, platform plugins |
| Data | Domain and `core` abstractions | Presentation widgets or route types |
| Presentation | Domain, data providers, and `core` UI primitives | Direct SQL, HTTP, Firebase, or plugin calls |
| Core | Other core primitives only where unavoidable | Feature presentation code |

- Repository interfaces live in `domain`; data classes implement them.
- Every layer boundary returns `Result<T, Failure>` rather than throwing errors upward.
- `Fake*` implementations are concrete, working development adapters, never empty placeholders.
- Providers compose dependencies at the application edge; no mutable global service locator is used.
- Generated files are implementation detail only and excluded from strict analysis.

## Recognition data flow

1. The scanner captures 5-10 quality-scored JPEG frames and barcode evidence.
2. `ScannerRecognitionWorkflow` resolves the barcode's packaging template before issuing a context-aware pass.
3. `DualPathExpiryRecognitionService` selects ML Kit or FastAPI using connectivity, confidence, and user privacy preferences.
4. Both paths submit OCR text to the pure-Dart `DateValidationEngine`; cloud OCR never bypasses local validation.
5. The engine identifies EXP/MFG/LOT context, corrects documented OCR confusions, checks chronology, and returns confidence factors.
6. High-confidence dates can be saved; otherwise the UI requires a date confirmation.
7. Confirmation saves local inventory first, queues anonymized feedback when needed, and schedules a local reminder.

## Offline and synchronization behavior

```mermaid
sequenceDiagram
  participant UI as "Flutter UI"
  participant DB as "Drift SQLite"
  participant Queue as "Offline queue"
  participant API as "FastAPI / Firebase"

  UI->>DB: Save inventory or feedback intent
  DB-->>UI: Local Result success
  UI->>Queue: Queue optional remote work
  Queue->>API: Retry with exponential backoff when online
  API-->>Queue: Acknowledge or typed failure
  Queue->>DB: Mark synced or retain retry state
```

Drift is always authoritative on the device. Firestore exists only as a sync replica after authenticated Firebase initialization. The Dio retry and durable offline queue make network loss an expected state, not an exception path.

## Navigation and configuration

`go_router` route descriptors keep navigation typed without code-generated routes. `AppEnvironment` reads only compile-time Dart defines for flavor, endpoint, logging, and optional Firebase activation. Android product flavors are `dev`, `staging`, and `prod`; the platform-specific values and credentials never belong in source control.

## Test strategy

- Domain: deterministic unit tests cover validation formats, correction rules, routing, capture guidance, urgency, and reminder policy.
- Data: repository, queue, and adapter tests use `mocktail` or in-memory fakes.
- Presentation: widget tests cover launch, inventory filters, and confirmation affordances.
- Integration: `integration_test/scan_flow_test.dart` executes a weak scan through routing, barcode context, confirmation, inventory, feedback, and reminder persistence on Android instrumentation.

See `docs/EVALUATION.md` for the separate research-accuracy experiment; application test coverage must not be mistaken for OCR accuracy.
