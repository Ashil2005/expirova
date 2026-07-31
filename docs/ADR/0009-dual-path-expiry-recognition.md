# ADR 0009: Confidence-aware dual-path expiry recognition

- Status: Accepted
- Date: 2026-07-31

## Context

Fast mobile OCR preserves privacy and latency but cannot reliably recover every faded, reflective, curved, or blurred expiry label. Sending every frame to the backend wastes bandwidth and violates a user's expectation of a local fast path.

## Decision

Define one ExpiryRecognitionService contract and implement it with an on-device ML Kit gateway plus a FastAPI cloud gateway. A pure RecognitionStrategy chooses the route from connectivity, explicit cloud consent, user mode, multi-frame quality, validation disposition, and calibrated confidence. Balanced mode runs ML Kit first and escalates only below threshold or when validation needs confirmation. Cloud failures retain a usable local result when one exists.

Captured frame bursts contain five to ten JPEGs. The camera adapter samples luminance contrast and saturation to guide focus and glare correction; it is intentionally only guidance, not a substitute for OCR confidence. Barcode-derived templates are loaded after initial barcode recovery and applied to the final validation pass.

## Consequences

All paths return the same explainable validation report, so UI confirmation and feedback work identically regardless of model location. Fakes are available for tests and development, while real ML Kit and FastAPI adapters remain isolated behind interfaces. Current ML Kit packages require Android/iOS mobile targets; iOS deployment is raised to 15.5 and camera privacy declarations are included.