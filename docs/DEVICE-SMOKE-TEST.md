# Physical Device Smoke Test

**Status:** Written for a real Android phone; no step below has been claimed as passed in this repository. Record the APK filename, Git commit, Android version, device model, and diagnostics copy with every failed run.

## Preconditions

1. Use an arm64 Android 13+ phone and confirm with `adb shell getprop ro.product.cpu.abi`.
2. Start the selected local backend from the repository root. For a physical phone, replace `<LAN-IP>` with the workstation's LAN address; `10.0.2.2` works only on an emulator.
3. Build and install a debug arm64 artifact so no signing key is needed:

   ```powershell
   flutter build apk --debug --split-per-abi --target-platform android-arm64 --flavor dev --dart-define=FLAVOR=dev --dart-define=API_BASE_URL=http://<LAN-IP>:8000 --dart-define=ENABLE_FIREBASE=false
   adb install -r build\app\outputs\flutter-apk\app-arm64-v8a-dev-debug.apk
   ```

4. Keep one real packaged product with a visible barcode and date panel ready. Do not upload photographs containing people, addresses, or patient information.

## Checklist

1. **Install and launch** — [ ] PASS [ ] FAIL. Open the `dev` app after `adb install`; it reaches the scanner without a startup crash. **If failed, record:** `adb install` output, APK filename/size, and `adb logcat -d` around the crash.
2. **Camera permission rationale** — [ ] PASS [ ] FAIL. The scanner first shows an Expiro rationale and `Allow camera`; Android's prompt appears only after tapping it. Deny once and confirm inventory remains usable; deny permanently and confirm `Open app settings` is offered. **If failed, record:** Android permission state, screenshot, and whether a prompt appeared at app start.
3. **Camera preview and guidance** — [ ] PASS [ ] FAIL. Grant camera access; a rear preview opens and the overlay changes among `Hold steady`, `Move closer`, or `Glare detected` as conditions change. **If failed, record:** camera count/resolution from Diagnostics and the displayed scanner error.
4. **Barcode read** — [ ] PASS [ ] FAIL. Center the real product barcode and capture a burst; record the decoded barcode shown by the result. **If failed, record:** barcode symbology, distance, lighting, and whether on-device recognition reported a typed failure.
5. **Burst capture** — [ ] PASS [ ] FAIL. Tap `Capture 7 frames` while holding the date panel inside the target box; the app completes or reports a safe error without freezing. **If failed, record:** guidance state, elapsed time, any error code, and whether camera preview returns afterward.
6. **On-device OCR** — [ ] PASS [ ] FAIL. In Settings select `On-device only`, scan the date panel, and record raw text, recovered date, confidence, and recognition source. **If failed, record:** all four values plus a non-sensitive crop/photo identifier, not a customer image.
7. **Cloud escalation** — [ ] PASS [ ] FAIL. Start the selected LAN backend, select `Cloud preferred`, scan again, and confirm the result source is cloud-backed rather than an on-device fallback. **If failed, record:** Diagnostics API base URL/connectivity, server console output, HTTP status, and returned raw text.
8. **Human confirmation** — [ ] PASS [ ] FAIL. For a low-confidence or edited date, choose the correct expiry date and save; the snackbar states that the item was added. **If failed, record:** confidence, suggested date, chosen date, and snackbar text.
9. **Inventory persistence** — [ ] PASS [ ] FAIL. Open Inventory, find the saved item, then force-close and reopen the app; the same item remains. **If failed, record:** item barcode/name, Drift database path/schema version from Diagnostics, and any storage failure code.
10. **Reminder permission and scheduling** — [ ] PASS [ ] FAIL. Enable reminders in Settings, save an item with an expiry within six days, and confirm Android asks notification permission at save time rather than app launch. After allowing, Diagnostics reports a scheduled reminder count. **If failed, record:** notification permission status before/after, selected expiry, scheduled count, and snackbar text.
11. **Reboot survival** — [ ] PASS [ ] FAIL. Follow the complete procedure in `docs/MANUAL-TEST-PLAN.md`: reboot with an active reminder, leave the app closed, and wait through the delivery window. **If failed, record:** OEM/Android version, timezone, `adb shell dumpsys alarm`, delivery delay, and Logcat lines containing `flutter_local_notifications`.
12. **Diagnostics report** — [ ] PASS [ ] FAIL. Open Settings → Device diagnostics, refresh it, and copy the report. It must show real flavor, API URL, connectivity, Firebase status, camera probe/resolution, both ML Kit bridges, notification state, native reminder count, Drift path/schema, offline queue depth, and last recorded failure. **If failed, record:** copied report, screenshot, and the exact row that is stale or unavailable.

A single completed run is a smoke result, not proof of CV accuracy, notification reboot reliability, or compatibility across OEM devices. Keep completed checklists with the capstone evaluation evidence.