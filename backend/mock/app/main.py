from datetime import UTC, datetime
from typing import Annotated
from uuid import uuid4

from fastapi import Body, FastAPI, Header, HTTPException, Response, status

from .fixtures import (
    DEFAULT_BARCODE,
    DEFAULT_REGIONS,
    PACKAGING_TEMPLATES,
    initial_station_result,
    now_utc,
    recognition_text_for,
)
from .models import (
    DateCorrectionRequest,
    ExpiryRecognitionRequest,
    ExpiryRecognitionResponse,
    FeedbackReceipt,
    HealthResponse,
    PackagingTemplateResponse,
    StationBatchResultResponse,
    StationFrameReceipt,
    StationSnapshotResponse,
    StationState,
)

app = FastAPI(
    title="Expiro Mock Backend",
    version="0.1.0",
    description="Runnable development mock for the Expiro mobile and scan-station API contract.",
)

_feedback_receipts: list[FeedbackReceipt] = []
_station_results: dict[str, list[StationBatchResultResponse]] = {}


@app.get("/health", response_model=HealthResponse, tags=["health"])
async def health() -> HealthResponse:
    """Returns a lightweight readiness signal for local developer tooling."""

    return HealthResponse(timestamp=now_utc())


@app.get(
    "/v1/products/{barcode}/packaging-template",
    response_model=PackagingTemplateResponse,
    tags=["products"],
)
async def packaging_template(barcode: str) -> PackagingTemplateResponse:
    """Loads template context that constrains date validation for a product barcode."""

    return PACKAGING_TEMPLATES.get(
        barcode,
        PackagingTemplateResponse(
            id=f"generic-{barcode}",
            barcode=barcode,
            expected_formats=["dayMonthYearSlash", "textualMonthYear"],
            expected_label_hint="Locate the dot-matrix date panel",
        ),
    )


@app.post(
    "/v1/recognition/expiry",
    response_model=ExpiryRecognitionResponse,
    tags=["recognition"],
)
async def recognize_expiry(request: ExpiryRecognitionRequest) -> ExpiryRecognitionResponse:
    """Returns fused OCR text representative of enhancement, region selection, and OCR stages."""

    raw_text, confidence = recognition_text_for(request.barcode)
    return ExpiryRecognitionResponse(
        barcode=request.barcode or DEFAULT_BARCODE,
        raw_text=raw_text,
        confidence=confidence,
        regions=DEFAULT_REGIONS,
        processing_path="mock:yolov8-region+realesrgan+paddleocr+frame-fusion",
    )


@app.post(
    "/v1/feedback/date-corrections",
    response_model=FeedbackReceipt,
    status_code=status.HTTP_202_ACCEPTED,
    tags=["feedback"],
)
async def submit_date_correction(request: DateCorrectionRequest) -> FeedbackReceipt:
    """Acknowledges anonymized correction metadata and intentionally discards source imagery."""

    receipt = FeedbackReceipt(
        feedback_id=f"feedback-{uuid4()}",
        accepted_at=now_utc(),
        retained_fields=[
            "raw_text",
            "suggested_expiry",
            "confirmed_expiry",
            "barcode",
            "confidence",
        ],
    )
    _feedback_receipts.append(receipt)
    return receipt


@app.get(
    "/v1/stations/{station_id}/snapshot",
    response_model=StationSnapshotResponse,
    tags=["stations"],
)
async def station_snapshot(station_id: str) -> StationSnapshotResponse:
    """Provides current station state and the most recent frame-derived batch results."""

    results = _station_results.setdefault(station_id, [initial_station_result(station_id)])
    return StationSnapshotResponse(
        station=StationState(
            id=station_id,
            status="capturing" if len(results) % 2 == 0 else "idle",
            mac_address="24:6F:28:AB:CD:01",
            last_seen_at=now_utc(),
        ),
        results=list(reversed(results[-50:])),
    )


@app.post(
    "/v1/stations/{station_id}/frames",
    response_model=StationFrameReceipt,
    status_code=status.HTTP_202_ACCEPTED,
    tags=["stations"],
)
async def ingest_station_frame(
    station_id: str,
    image: Annotated[bytes, Body(media_type="image/jpeg", min_length=1)],
    x_capture_id: Annotated[str | None, Header()] = None,
    x_barcode: Annotated[str | None, Header()] = None,
    x_product_name: Annotated[str | None, Header()] = None,
) -> StationFrameReceipt:
    """Accepts a raw JPEG from firmware and exposes a realistic result through station polling."""

    if len(image) > 8_000_000:
        raise HTTPException(status_code=413, detail="JPEG frame exceeds the 8 MB contract limit.")
    capture_id = x_capture_id or f"capture-{uuid4()}"
    received_at = now_utc()
    result = StationBatchResultResponse(
        id=f"result-{capture_id}",
        barcode=x_barcode or DEFAULT_BARCODE,
        product_name=x_product_name or "Station-scanned oral rehydration salts",
        expiry_at=datetime(2027, 8, 31, tzinfo=UTC),
        confidence=0.87,
        received_at=received_at,
    )
    _station_results.setdefault(station_id, []).append(result)
    return StationFrameReceipt(
        station_id=station_id,
        capture_id=capture_id,
        accepted_at=received_at,
        bytes_received=len(image),
        result=result,
    )


@app.get("/v1/mock/feedback-count", tags=["development"], include_in_schema=False)
async def feedback_count() -> dict[str, int]:
    """Exposes mock-only in-memory feedback count for test and demo diagnostics."""

    return {"count": len(_feedback_receipts)}


@app.options("/{full_path:path}", include_in_schema=False)
async def options_response(full_path: str) -> Response:
    """Provides permissive development preflight behavior without adding production policy claims."""

    return Response(
        status_code=status.HTTP_204_NO_CONTENT,
        headers={
            "Access-Control-Allow-Origin": "*",
            "Access-Control-Allow-Methods": "GET,POST,OPTIONS",
            "Access-Control-Allow-Headers": "Content-Type,X-Capture-Id,X-Barcode,X-Product-Name",
        },
    )
