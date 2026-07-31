# ADR 0012: Snapshot-based scan-station monitoring

- Status: Accepted
- Date: 2026-07-31

## Context

Fixed ESP32-S3 stations may be unavailable while student developers work on the mobile app. The operator interface still needs durable pairing state, recent batch results, and a clear path to the eventual FastAPI station contract.

## Decision

Store paired station metadata and batch results in the local SQLite authority. Poll a typed FastAPI snapshot gateway at a modest interval and persist every received update before presentation. Compose it with an explicitly named `FakeStationLiveFeedGateway` fallback so app demonstrations and UI tests work before physical stations or the mock backend are reachable.

## Consequences

Operators retain the last known status and recent results during outages, and hardware-free development does not require a hidden mock. The backend mock implements the same snapshot shape in Phase 6. A future production rollout can replace polling with authenticated push or WebSocket updates behind the same gateway contract.
