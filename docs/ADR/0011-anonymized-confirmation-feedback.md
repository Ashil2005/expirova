# ADR 0011: Anonymized confirmation feedback queue

- Status: Accepted
- Date: 2026-07-31

## Context

Low-confidence expiry results need human confirmation for safety, and those corrections are valuable research evidence. Retaining packaging images, account identifiers, or unreviewed OCR artifacts would expand privacy risk without being necessary for date-correction learning.

## Decision

When a user confirms a result that required confirmation, persist an immutable `TrainingFeedback` record containing OCR text, optional barcode, proposed date, confirmed date, and confidence. Do not retain source frames or user identity. Queue records locally first and upload only through an explicit user action to the typed FastAPI feedback gateway. Mark records uploaded only after a successful response; failed records remain visible and durable for retry.

## Consequences

The scanner's confirmation action has a traceable research contribution without silently transmitting packaging data. The feedback screen is transparent about queued versus uploaded state. Backend retention policy and anonymization review remain documented deployment concerns rather than hidden client behavior.
