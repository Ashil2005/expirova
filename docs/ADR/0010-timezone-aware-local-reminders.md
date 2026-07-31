# ADR 0010: Timezone-aware local expiry reminders

- Status: Accepted
- Date: 2026-07-31

## Context

Expiry alerts must remain useful without network access, follow the device's local daylight-saving rules, and recover after Android reboots. Reminders cannot be treated as transient UI timers because a pharmacy or supermarket user may not reopen the app before the expiry window.

## Decision

Persist reminder records in the local Drift-backed SQLite authority before scheduling a native notification. Use `flutter_local_notifications` behind the `NotificationScheduler` contract and obtain the device IANA timezone through `flutter_timezone`, with `timezone` converting UTC records to platform schedule times. Android declares the notification, boot-completed, receiver, multidex, and desugaring configuration required by the compatible plugin release. Active records are rescheduled through a startup provider and the Android receiver handles device reboot delivery.

The currently newest `flutter_local_notifications` release requires Flutter 3.38.1, above the supplied Flutter 3.27.4 SDK. Use 19.5.0, the newest stable release that resolves against this toolchain, and record the upgrade review in the package-risk section of the README.

## Consequences

Reminder state remains inspectable and user-controllable offline; snooze and stop actions update both local authority and native schedule state. Platform calls stay behind an interface with a working fake for tests. The team must reassess the notification plugin when Flutter is upgraded and test exact-alarm behavior only if the product later needs precise, rather than inexact, scheduling.
