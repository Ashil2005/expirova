---
description: Run the full Expiro done gate one command at a time, clear EXPIRO_OCR_ENGINE, and report PASS/FAIL per step with real output tails.
---

# Done Gate Workflow

Follow canonical rules in `AGENTS.md`. Use Windows PowerShell 5.1 syntax (no `&&`, no `$pid`, use `.venv\Scripts\python.exe -m <tool>`). Run each step one command at a time from `D:\fluter\Expriova`.

## Steps

1. Confirm the workspace root is `D:\fluter\Expriova` (stop if it is not):

```powershell
Get-Location
```

2. Format Dart code:

```powershell
dart format .
```

3. Run static analysis:

```powershell
flutter analyze
```

4. Run Flutter unit and widget tests:

```powershell
flutter test
```

5. Run `backend/mock` contract tests using the mock virtual environment (not global `python`):

```powershell
Push-Location backend/mock
.\.venv\Scripts\python.exe -m unittest discover -s tests -v
Pop-Location
```

6. Run `backend/service` tests with the fake OCR engine, then immediately clear `EXPIRO_OCR_ENGINE`:

```powershell
Push-Location backend/service
$env:EXPIRO_OCR_ENGINE = 'fake'
.\.venv\Scripts\python.exe -m unittest discover -s tests -v
Pop-Location
Remove-Item Env:EXPIRO_OCR_ENGINE -ErrorAction SilentlyContinue
```

> Warning: always clear `EXPIRO_OCR_ENGINE` after this step. A leftover `EXPIRO_OCR_ENGINE=fake` silently invalidates subsequent real-OCR experiments.

7. Run dataset tooling tests:

```powershell
backend\service\.venv\Scripts\python.exe -m unittest discover -s dataset\tests -v
```

8. Verify `EXPIRO_OCR_ENGINE` is cleared (must print `False`):

```powershell
Test-Path Env:EXPIRO_OCR_ENGINE
```

9. Optional (Android-facing changes only): build the dev debug APK:

```powershell
flutter build apk --debug --flavor dev --dart-define=FLAVOR=dev --dart-define=API_BASE_URL=http://10.0.2.2:8000 --dart-define=ENABLE_FIREBASE=false
```

## Reporting

- Report a summary table with `Step | PASS/FAIL/UNVERIFIED` and paste real output tails for every executed command.
- Mark any unexecuted optional step `UNVERIFIED` with the reason.
- If a step fails, report the real failure output; never mask a failure by changing dependency or SDK versions.
