# Manual Test Plan

## Android reboot-safe reminders

**Status:** Unverified on real hardware. The manifest contains the required `RECEIVE_BOOT_COMPLETED` permission plus `ScheduledNotificationReceiver` and `ScheduledNotificationBootReceiver`, but this procedure must be completed on a physical Android device before claiming reboot safety.

### Preconditions

- A physical Android 13+ device with USB debugging enabled. Do not use this as the only emulator check.
- Install the verified dev APK:

  ```powershell
  adb install -r build\app\outputs\flutter-apk\app-dev-debug.apk
  ```

- Start the mock server if the selected scan flow uses the cloud route.
- Grant the Android notification permission through the app's **Allow notifications** action.
- Keep battery optimization at its default setting; record any OEM-specific restrictions instead of disabling them silently.

### Procedure

1. Launch the `dev` flavor and complete the normal scan-confirmation save flow that creates an active reminder.
2. Open **Reminders** and record the product name, displayed next-alert time, and current device timezone. Confirm the active reminder row survives closing and reopening the app.
3. For a practical same-session test, use a disposable test record whose computed reminder is near the current time. The production policy is inexact (`AndroidScheduleMode.inexactAllowWhileIdle`), so allow at least a 15-minute delivery window; do not claim exact timing.
4. Before rebooting, capture `adb shell dumpsys alarm` and note any package entry for `com.expiro.expiro.dev`.
5. Reboot without opening the app afterward:

   ```powershell
   adb reboot
   adb wait-for-device
   ```

6. Unlock the device, leave the app closed, and wait through the recorded delivery window. Confirm that the notification appears in the system tray.
7. Open Expiro and confirm the same reminder is still visible in **Reminders**. Record whether it fired once, whether it was duplicated, and the actual delivery delay.
8. Stop or delete the disposable reminder, then confirm it no longer appears after one additional reboot.

### Pass criteria

- The scheduled notification arrives after reboot while the app remains closed.
- The reminder remains active in local storage and is not duplicated.
- Stopping the reminder prevents it from returning after the follow-up reboot.

### Failure record

Capture the Android version/OEM, app build timestamp, timezone, notification permission state, `dumpsys alarm` output, and Logcat lines containing `flutter_local_notifications`. A failed or delayed delivery is an unverified result until reproduced and investigated; it is not evidence that the receiver declaration works.
