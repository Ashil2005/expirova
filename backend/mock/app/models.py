from datetime import datetime
from typing import Annotated

from pydantic import BaseModel, Field


class HealthResponse(BaseModel):
    """Reports whether the mock service is ready for mobile development."""

    status: str = "ok"
    service: str = "expiro-mock"
    timestamp: datetime


class FramePayload(BaseModel):
    """Carries one JPEG frame encoded by the Flutter cloud-recognition gateway."""

    id: str = Field(min_length=1, max_length=128)
    jpeg_base64: str = Field(min_length=4)


class PackagingTemplateHint(BaseModel):
    """Limits cloud parsing with barcode-derived format and label context."""

    id: str
    expected_formats: list[str] = Field(default_factory=list)
    expected_label_hint: str | None = None


class ExpiryRecognitionRequest(BaseModel):
    """Represents a consented multi-frame recognition request from the mobile app."""

    barcode: str | None = Field(default=None, max_length=64)
    frames: Annotated[list[FramePayload], Field(min_length=5, max_length=10)]
    template: PackagingTemplateHint | None = None


class OcrRegion(BaseModel):
    """Describes the backend-selected expiry region for debugging and future overlays."""

    label: str
    confidence: float = Field(ge=0, le=1)
    normalized_bounds: tuple[float, float, float, float]


class ExpiryRecognitionResponse(BaseModel):
    """Returns fused OCR evidence that Flutter validates again with pure Dart."""

    barcode: str | None = None
    raw_text: str
    confidence: float = Field(ge=0, le=1)
    regions: list[OcrRegion]
    processing_path: str


class PackagingTemplateResponse(BaseModel):
    """Returns barcode-derived expectations available before cloud recognition."""

    id: str
    barcode: str
    expected_formats: list[str]
    expected_label_hint: str | None = None
    historical_correction_hints: list[str] = Field(default_factory=list)


class DateCorrectionRequest(BaseModel):
    """Captures anonymized human confirmation data without source images or user identity."""

    raw_text: str = Field(min_length=1, max_length=2000)
    suggested_expiry: datetime | None = None
    confirmed_expiry: datetime
    barcode: str | None = Field(default=None, max_length=64)
    confidence: float = Field(ge=0, le=1)


class FeedbackReceipt(BaseModel):
    """Acknowledges durable acceptance of anonymized correction evidence."""

    feedback_id: str
    accepted_at: datetime
    retained_fields: list[str]


class StationState(BaseModel):
    """Represents status metadata for a paired ESP32-S3 scan station."""

    id: str
    status: str
    mac_address: str | None = None
    last_seen_at: datetime | None = None


class StationBatchResultResponse(BaseModel):
    """Represents a recently recovered batch result delivered to the mobile operator UI."""

    id: str
    barcode: str | None = None
    product_name: str
    expiry_at: datetime | None = None
    confidence: float = Field(ge=0, le=1)
    received_at: datetime


class StationSnapshotResponse(BaseModel):
    """Bundles station health and recent batch results for a polling mobile client."""

    station: StationState
    results: list[StationBatchResultResponse]


class StationFrameReceipt(BaseModel):
    """Acknowledges one raw JPEG posted by a fixed scan station."""

    station_id: str
    capture_id: str
    accepted_at: datetime
    bytes_received: int = Field(ge=1)
    result: StationBatchResultResponse
