# API Contract

`openapi.yaml` is the source of truth for the mobile app, FastAPI mock, and ESP32 station. All dates use ISO 8601 UTC strings. All JSON fields use `snake_case`.

## Mobile endpoints

| Endpoint | App adapter | Purpose |
| --- | --- | --- |
| `GET /v1/products/{barcode}/packaging-template` | Packaging-template repository | Supplies expected formats and label placement after barcode recovery. |
| `POST /v1/recognition/expiry` | `FastApiCloudRecognitionGateway` | Accepts 5-10 Base64 JPEG frames and returns fused OCR evidence. Flutter revalidates all returned text with `DateValidationEngine`. |
| `POST /v1/feedback/date-corrections` | `FastApiFeedbackUploadGateway` | Accepts user-confirmed OCR correction metadata; no images or identity fields are sent. |
| `GET /v1/stations/{stationId}/snapshot` | `FastApiStationLiveFeedGateway` | Returns paired-station status and recent batch results for polling UI. |

## Station frame upload

The ESP32 sends a single frame to `POST /v1/stations/{stationId}/frames` with:

- `Content-Type: image/jpeg`
- `X-Capture-Id`: a unique capture ID used for idempotency
- `X-Barcode`: optional local barcode value
- `X-Product-Name`: optional display label
- Raw JPEG bytes as the request body, capped at 8 MB

The backend returns `202 Accepted` with a provisional result. The mobile app sees the result through the snapshot endpoint. Production firmware must use HTTPS and a provisioned per-station credential; the mock intentionally omits authentication.

## Error behavior

- `400`: invalid body, invalid frame count, or invalid metadata
- `404`: unsupported product or station in production deployment
- `413`: JPEG or recognition payload exceeds the configured limit
- `503`: heavy CV/ML pipeline unavailable; the app retains a valid local result where possible

## Mock server

Run `backend/mock` with the commands in `backend/mock/README.md`. It serves Swagger UI at `/docs` and returns deterministic, realistic fixtures until production ML binaries are integrated.
