# API Contract

`openapi.yaml` is the committed source of truth for contractual mobile, station, mock, and real-service fields. All dates use ISO 8601 UTC strings and JSON uses `snake_case`. Phase 9 intentionally left that file byte-identical: Flutter's `FastApiCloudRecognitionGateway` consumes `barcode`, `raw_text`, and `confidence` and ignores unknown JSON keys.

`backend/mock` and `backend/service` both implement the documented endpoint paths. The mock returns deterministic fixtures. The real local service adds a non-contractual `processing_metadata` object for diagnostics (stage timings, frame counts, detector/engine, glare fraction, and typed OCR errors); consumers must treat it as optional.

## Mobile endpoints

| Endpoint | App adapter | Purpose |
| --- | --- | --- |
| `GET /v1/products/{barcode}/packaging-template` | Packaging-template repository | Supplies expected formats and label placement after barcode recovery. |
| `POST /v1/recognition/expiry` | `FastApiCloudRecognitionGateway` | Accepts 5-10 base64 JPEG frames and returns OCR evidence. Flutter always revalidates returned text with `DateValidationEngine`. |
| `POST /v1/feedback/date-corrections` | `FastApiFeedbackUploadGateway` | Accepts user-confirmed OCR correction metadata; no images or identity fields are sent. |
| `GET /v1/stations/{stationId}/snapshot` | `FastApiStationLiveFeedGateway` | Returns paired-station status and recent batch results for polling UI. |

## Station frame upload

The ESP32 sends a single frame to `POST /v1/stations/{stationId}/frames` with:

- `Content-Type: image/jpeg`
- `X-Capture-Id`: a unique capture ID used for idempotency
- `X-Barcode`: optional local barcode value
- `X-Product-Name`: optional display label
- Raw JPEG bytes as the request body, capped at 8 MB

The local real service runs that JPEG through its classical path and returns `202 Accepted`; it does not yet normalize an expiry date server-side. The mobile app sees the provisional result through the snapshot endpoint. Production firmware still needs HTTPS and a provisioned per-station credential.

## Current local error behavior

- FastAPI request-model validation currently returns its standard `422` response for malformed recognition payloads.
- The station endpoint returns `413` when a JPEG exceeds 8 MB.
- A real PaddleOCR initialization/download/prediction failure does **not** crash the service: recognition returns HTTP `200` with `raw_text: "NO_READ"`, `confidence: 0`, and a typed `processing_metadata.ocr_error` code.
- `backend/mock` returns fixtures and does not simulate all production failures.

`openapi.yaml` contains the intended production error contract. Mapping all local service failures to production-specific 400/404/503 responses, authenticating callers, and enforcing retention/rate policies remain roadmap work.

## Run a local backend

**Mock fixture:** follow `backend/mock/README.md` or `docs/SETUP.md`.

**Real service:**

```powershell
Push-Location backend/service
.\.venv\Scripts\python.exe -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

Use one backend on a given port. The first real PaddleOCR request may download models; set `EXPIRO_OCR_ENGINE=fake` only for unit tests and CI, never for an experiment result.