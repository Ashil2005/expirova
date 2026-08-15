# Expiro Recognition Service

This is the real local FastAPI path for Expiro. It keeps `openapi.yaml` request/response fields compatible with Flutter while adding optional `processing_metadata` diagnostics. `backend/mock` remains the deterministic offline fixture.

## Run

```powershell
Push-Location backend/service
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
python -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

The default OCR engine is `PaddleOcrEngine`. The first real request downloads public PP-OCRv5 model files into the user's PaddleX cache. Do not commit those model files. On the verified Windows environment, the adapter uses the CPU `paddle` engine with oneDNN/MKLDNN and CINN disabled because the default oneDNN path failed.

Use `EXPIRO_OCR_ENGINE=fake` only for CI and deterministic interface tests.

## Pipeline

1. Decode JPEG/base64 and normalize EXIF orientation.
2. Denoise, CLAHE, suppress compact glare, rectify document edges, sharpen, and retain grayscale plus threshold variants.
3. Score/align a burst and median-fuse usable frames.
4. Run full-frame OCR, create heuristic date ROIs, then re-read focused regions.
5. Return OCR evidence for Flutter's `DateValidationEngine`; this service does not choose the expiry date.

`YoloRegionDetector` is intentionally unimplemented until a versioned ONNX model exists. No trained Expiro model, production authentication, persistent feedback store, deployment, or packaging accuracy result exists yet.

## Verify

```powershell
Push-Location backend/service
$env:EXPIRO_OCR_ENGINE = 'fake'
.\.venv\Scripts\python.exe -m unittest discover -s tests -v
Pop-Location
```

For current verified/unverified claims and research next steps, read `docs/STATE.md` and `docs/ROADMAP.md`.
