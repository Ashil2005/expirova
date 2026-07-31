# ADR 0008: Durable offline HTTP queue with bounded retries

- Status: Accepted
- Date: 2026-07-31

## Context

A supermarket aisle often has intermittent connectivity. Losing consented feedback, station acknowledgements, or other user-approved side effects makes offline-first claims unreliable, while endlessly retrying can drain battery and duplicate work.

## Decision

Keep Dio internal to a typed `ApiClient` boundary. Attach access-token, sanitized logging, offline-queue, and bounded exponential-retry interceptors. Queue only explicit non-GET JSON requests, strip credentials from stored headers, persist them in Drift, and replay them FIFO after their next-attempt time. Binary image uploads remain dedicated recognition operations and are never silently serialized into the generic queue.

## Consequences

Repositories receive typed `NetworkFailure` values rather than Dio exceptions. Offline intent is durable and inspectable, while unsupported payloads fail visibly for the UI to explain or retry. Replay backoff is capped by exponent and is testable with an injected clock instant.