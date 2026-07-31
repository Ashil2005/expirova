"""Runnable FastAPI surface for the real classical-CV and PaddleOCR recognition service."""

from __future__ import annotations

import base64
from datetime import UTC, datetime
from typing import Annotated
from uuid import uuid4

from fastapi import Body, FastAPI, Header, HTTPException, Request, Response, status

from pipeline.recognition import RecognitionPipeline

from .factory import create_recognition_pipeline
from .models import (
    DateCorrectionRequest,
    ExpiryRecognitionRequest,
    ExpiryRecognitionResponse,
    FeedbackReceipt,
    HealthResponse,
    OcrRegion,
    PackagingTemplateResponse,
    StationBatchResultResponse,
    StationFrameReceipt,
    StationSnapshotResponse,
    StationState,
)

DEFAULT_BARCODE = "8901234567890"

app = FastAPI(
    title="Expiro Recognition Service",
    version="0.2.0",
    description="Classical CV, heuristic region detection, and PaddleOCR expiry recovery.",
)
app.state.pipeline = create_recognition_pipeline()
app.state.feedback_receipts = []
app.state.station_results = {}


@app.get("/health", response_model=HealthResponse, tags=["health"])
async def health() -> HealthResponse:
    """Reports HTTP readiness; OCR weights are intentionally loaded only on first scan."""

    return HealthResponse(timestamp=_now_utc())


@app.get(
    "/v1/products/{barcode}/packaging-template",
    response_model=PackagingTemplateResponse,
    tags=["products"],
)
async def packaging_template(barcode: str) -> PackagingTemplateResponse:
    """Returns a conservative generic template until product-template persistence is implemented."""

    return PackagingTemplateResponse(
        id=f"generic-{barcode}",
        barcode=barcode,
        expected_formats=["dayMonthYearSlash", "textualMonthYear"],
        expected_label_hint="Locate the dot-matrix date panel",
    )


@app.post(
    "/v1/recognition/expiry",
    response_model=ExpiryRecognitionResponse,
    tags=["recognition"],
)
async def recognize_expiry(
    request: ExpiryRecognitionRequest,
    http_request: Request,
) -> ExpiryRecognitionResponse:
    """Runs the real pipeline and keeps the mobile client's existing response fields unchanged."""

    pipeline: RecognitionPipeline = http_request.app.state.pipeline
    outcome = pipeline.recognize([frame.jpeg_base64 for frame in request.frames])
    return ExpiryRecognitionResponse(
        barcode=request.barcode or DEFAULT_BARCODE,
        raw_text=outcome.raw_text,
        confidence=outcome.confidence,
        regions=[
            OcrRegion(
                label=region.label,
                confidence=region.confidence,
                normalized_bounds=region.normalized_bounds,
            )
            for region in outcome.regions
        ],
        processing_path=outcome.processing_path,
        processing_metadata=outcome.processing_metadata,
    )


@app.post(
    "/v1/feedback/date-corrections",
    response_model=FeedbackReceipt,
    status_code=status.HTTP_202_ACCEPTED,
    tags=["feedback"],
)
async def submit_date_correction(request: DateCorrectionRequest, http_request: Request) -> FeedbackReceipt:
    """Acknowledges anonymized corrections without retaining source image material."""

    del request
    receipt = FeedbackReceipt(
        feedback_id=f"feedback-{uuid4()}",
        accepted_at=_now_utc(),
        retained_fields=["raw_text", "suggested_expiry", "confirmed_expiry", "barcode", "confidence"],
    )
    http_request.app.state.feedback_receipts.append(receipt)
    return receipt


@app.get(
    "/v1/stations/{station_id}/snapshot",
    response_model=StationSnapshotResponse,
    tags=["stations"],
)
async def station_snapshot(station_id: str, http_request: Request) -> StationSnapshotResponse:
    """Returns actual received-frame outcomes instead of a fixture batch result."""

    results = http_request.app.state.station_results.setdefault(station_id, [])
    return StationSnapshotResponse(
        station=StationState(
            id=station_id,
            status="capturing" if results else "idle",
            last_seen_at=_now_utc(),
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
    http_request: Request,
    x_capture_id: Annotated[str | None, Header()] = None,
    x_barcode: Annotated[str | None, Header()] = None,
    x_product_name: Annotated[str | None, Header()] = None,
) -> StationFrameReceipt:
    """Processes a station JPEG through the same CV/OCR path as mobile cloud escalation."""

    if len(image) > 8_000_000:
        raise HTTPException(status_code=413, detail="JPEG frame exceeds the 8 MB contract limit.")
    capture_id = x_capture_id or f"capture-{uuid4()}"
    pipeline: RecognitionPipeline = http_request.app.state.pipeline
    outcome = pipeline.recognize([base64.b64encode(image).decode("ascii")], condition="enhanced")
    received_at = _now_utc()
    result = StationBatchResultResponse(
        id=f"result-{capture_id}",
        barcode=x_barcode or DEFAULT_BARCODE,
        product_name=x_product_name or "Unidentified station product",
        confidence=outcome.confidence,
        received_at=received_at,
    )
    http_request.app.state.station_results.setdefault(station_id, []).append(result)
    return StationFrameReceipt(
        station_id=station_id,
        capture_id=capture_id,
        accepted_at=received_at,
        bytes_received=len(image),
        result=result,
    )


@app.options("/{full_path:path}", include_in_schema=False)
async def options_response(full_path: str) -> Response:
    """Retains local-development browser preflight behavior without production CORS claims."""

    del full_path
    return Response(
        status_code=status.HTTP_204_NO_CONTENT,
        headers={
            "Access-Control-Allow-Origin": "*",
            "Access-Control-Allow-Methods": "GET,POST,OPTIONS",
            "Access-Control-Allow-Headers": "Content-Type,X-Capture-Id,X-Barcode,X-Product-Name",
        },
    )


def _now_utc() -> datetime:
    return datetime.now(UTC)
