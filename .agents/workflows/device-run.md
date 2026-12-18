---
description: Configure adb reverse port forwarding for a USB-connected physical Android device, check port 8000 listeners, and print the dev run command without starting a backend.
---

# Physical Device Run Prep Workflow

Prepare USB port forwarding for a physical Android device in Windows PowerShell 5.1.

> Constraint: this workflow must **NOT** start `backend/mock` or `backend/service`.

## Steps

1. Confirm the physical Android device is connected and authorized:

```powershell
adb devices
```

2. Forward device port 8000 to workstation port 8000 over USB (re-run after every USB replug; LAN IP + firewall does not work on this workstation, and `10.0.2.2` is emulator-only):

```powershell
adb reverse tcp:8000 tcp:8000
```

3. Inspect port 8000 listeners to confirm at most one backend is listening:

```powershell
Get-NetTCPConnection -LocalPort 8000 -ErrorAction SilentlyContinue
```

- Confirm at most one `Listen` entry exists on port 8000 (never run `backend/mock` and `backend/service` simultaneously on port 8000).
- If more than one listener is present, report it so the user can stop the extra server.
- If no listener is present, note that port 8000 is idle and let the user start either `backend/mock` or `backend/service` in a separate terminal. Do not start a backend from this workflow.

4. Print the physical-device launch command verbatim:

```powershell
flutter run --flavor dev --dart-define=FLAVOR=dev --dart-define=API_BASE_URL=http://127.0.0.1:8000 --dart-define=ENABLE_FIREBASE=false
```
