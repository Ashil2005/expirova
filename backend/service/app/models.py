"""HTTP models that remain compatible with the committed mobile API contract."""

from datetime import datetime
from typing import Annotated

from pydantic import BaseModel, Field


class HealthResponse(BaseModel):
    """Reports service readiness without claiming that model weights are already cached."""

    status: str = "ok"
    service: str = "expiro-recognition-service"
    timestamp: datetime


class FramePayload(BaseModel):
    """Carries one consented JPEG from Flutter's bounded capture burst."""

    id: str = Field(min_length=1, max_length=128)
    jpeg_base64: str = Field(min_length=4)


class PackagingTemplateHint(BaseModel):
    """Carries optional barcode context without making the service depend on a product DB."""

    id: str
    expected_formats: list[str] = Field(default_factory=list)
    expected_label_hint: str | None = None


class ExpiryRecognitionRequest(BaseModel):
    """Represents the mobile app's five-to-ten-frame cloud escalation payload."""

    barcode: str | None = Field(default=None, max_length=64)
    frames: Annotated[list[FramePayload], Field(min_length=5, max_length=10)]
    template: PackagingTemplateHint | None = None


class OcrRegion(BaseModel):
    """Returns normalized coordinates so callers can render evidence without image transfer."""

    label: str
    confidence: float = Field(ge=0, le=1)
    normalized_bounds: tuple[float, float, float, float]


class ExpiryRecognitionResponse(BaseModel):
    """Preserves Flutter's consumed fields while adding non-breaking diagnostic metadata."""

    barcode: str | None = None
    raw_text: str
    confidence: float = Field(ge=0, le=1)
    regions: list[OcrRegion]
    processing_path: str
    processing_metadata: dict[str, object] = Field(default_factory=dict)


class PackagingTemplateResponse(BaseModel):
    """Supplies conservative product context until a real template registry is connected."""

    id: str
    barcode: str
    expected_formats: list[str]
    expected_label_hint: str | None = None
    historical_correction_hints: list[str] = Field(default_factory=list)


class DateCorrectionRequest(BaseModel):
    """Accepts anonymous confirmation feedback without retaining source images."""

    raw_text: str = Field(min_length=1, max_length=2000)
    suggested_expiry: datetime | None = None
    confirmed_expiry: datetime
    barcode: str | None = Field(default=None, max_length=64)
    confidence: float = Field(ge=0, le=1)


class FeedbackReceipt(BaseModel):
    """Acknowledges feedback that the in-memory development service received."""

    feedback_id: str
    accepted_at: datetime
    retained_fields: list[str]


class StationState(BaseModel):
    """Describes a station's observed activity for the existing polling UI."""

    id: str
    status: str
    mac_address: str | None = None
    last_seen_at: datetime | None = None


class StationBatchResultResponse(BaseModel):
    """Carries real OCR confidence while date parsing remains intentionally client-owned."""

    id: str
    barcode: str | None = None
    product_name: str
    expiry_at: datetime | None = None
    confidence: float = Field(ge=0, le=1)
    received_at: datetime


class StationSnapshotResponse(BaseModel):
    """Bundles station state and recent processing results for a polling client."""

    station: StationState
    results: list[StationBatchResultResponse]


class StationFrameReceipt(BaseModel):
    """Acknowledges JPEG ingestion after it enters the same real recognition pipeline."""

    station_id: str
    capture_id: str
    accepted_at: datetime
    bytes_received: int = Field(ge=1)
    result: StationBatchResultResponse
