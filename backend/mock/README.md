# Expiro runnable FastAPI mock

This server is the deterministic offline implementation of the mobile and ESP32 HTTP contract. It returns representative multi-frame OCR, package-template, station, and anonymized-feedback fixtures. It does **not** run YOLOv8, Real-ESRGAN, Restormer, OpenCV processing, burst fusion, or PaddleOCR.

`backend/service` is the separate real local classical-CV/PaddleOCR service. Keep this mock for fast, network-free UI, gateway, firmware, and contract development; select either backend only by the Flutter `API_BASE_URL`.

## Run

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r backend/mock/requirements.txt
python -m uvicorn app.main:app --app-dir backend/mock --host 0.0.0.0 --port 8000 --reload
```

Open `http://127.0.0.1:8000/docs` for Swagger UI. Android emulators should use `http://10.0.2.2:8000` through the `API_BASE_URL` Dart define.

## Verify

```powershell
Push-Location backend/mock
python -m unittest discover -s tests -v
Pop-Location
```

The test posts a raw JPEG payload exactly as the ESP32 skeleton does, then confirms it appears in the mobile station snapshot response.