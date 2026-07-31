# Expiro runnable FastAPI mock

This server implements the mobile and ESP32 contract before CV/ML binaries are available. It returns representative multi-frame OCR, package-template, station, and anonymized-feedback fixtures. It does **not** run YOLOv8, Real-ESRGAN, Restormer, or PaddleOCR.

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
