# ADR 0013: Contract-first mock backend

- Status: Accepted
- Date: 2026-07-31

## Context

The mobile client, research pipeline, and station firmware must be developed in parallel, while the production FastAPI CV/ML implementation depends on unavailable model binaries and evaluation data. Unspecified endpoint shapes would force each stream to guess about images, feedback privacy, and station batching.

## Decision

Publish `openapi.yaml` as the shared contract and implement a runnable FastAPI mock that validates the important request boundaries and returns deterministic, realistic fixtures. The mobile app always re-runs `DateValidationEngine` locally rather than treating cloud OCR text as a final date. The mock accepts five to ten Base64 mobile frames, accepts raw station JPEG bytes, and never persists image payloads or user identity.

## Consequences

All team members can exercise real HTTP behavior today and replace only the mock internals when YOLOv8, enhancement, fusion, and PaddleOCR arrive. The mock deliberately does not claim ML accuracy, authentication, durable storage, or production TLS; those responsibilities remain explicit production-backend work.
