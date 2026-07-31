# ADR 0007: Optional Firebase adapters behind feature contracts

- Status: Accepted
- Date: 2026-07-31

## Context

Firebase Auth, Firestore, and FCM accelerate capstone delivery but must not become the app's primary data source or leak provider types into presentation and domain code. Student developers also need an immediately runnable build before a shared Firebase project is provisioned.

## Decision

Expose authentication, inventory synchronization, push-token delivery, and Firebase initialization through typed interfaces returning `Result` values. Select official Firebase adapters only when `ENABLE_FIREBASE=true` and initialization succeeds; otherwise compose working `Fake*` adapters through Riverpod providers. Drift remains the offline source of truth and Firestore is a replica for authenticated sync.

## Consequences

The app starts safely in dev without committed Firebase configuration. Firebase project setup remains a deployment concern documented in the README, while emulator, unit, and widget tests can override interfaces without static SDK state. A production build that opts into Firebase but lacks valid platform files falls back to local fakes instead of crashing startup.