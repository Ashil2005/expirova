from datetime import UTC, datetime

from .models import OcrRegion, PackagingTemplateResponse, StationBatchResultResponse


DEFAULT_BARCODE = "8901234567890"

PACKAGING_TEMPLATES: dict[str, PackagingTemplateResponse] = {
    DEFAULT_BARCODE: PackagingTemplateResponse(
        id="oral-rehydration-salts-v2",
        barcode=DEFAULT_BARCODE,
        expected_formats=["dayMonthYearSlash", "textualMonthYear"],
        expected_label_hint="Black dot-matrix panel beside the batch number",
        historical_correction_hints=["JUL2027", "31/08/2027"],
    ),
}

DEFAULT_REGIONS = [
    OcrRegion(
        label="expiry_panel",
        confidence=0.91,
        normalized_bounds=(0.14, 0.62, 0.75, 0.23),
    )
]


def now_utc() -> datetime:
    """Returns a timezone-aware timestamp suitable for contract fixtures."""

    return datetime.now(UTC)


def recognition_text_for(barcode: str | None) -> tuple[str, float]:
    """Provides realistic noisy OCR evidence for the supplied barcode fixture."""

    if barcode == DEFAULT_BARCODE:
        return "MFG 12/2025 EXP 31/08/2027 LOT B8O51", 0.91
    return "BEST BEFORE JUL2027 MFG 08/2025 BATCH 0S81", 0.78


def initial_station_result(station_id: str) -> StationBatchResultResponse:
    """Returns a realistic result so an empty laboratory station screen remains demonstrable."""

    return StationBatchResultResponse(
        id=f"fixture-{station_id}-001",
        barcode=DEFAULT_BARCODE,
        product_name="Oral rehydration salts",
        expiry_at=datetime(2027, 8, 31, tzinfo=UTC),
        confidence=0.89,
        received_at=now_utc(),
    )
