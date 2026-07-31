# ADR 0015: Optional Firebase runtime configuration

- Status: Accepted
- Date: 2026-07-31

## Context

Development and CI must build without project-specific Firebase configuration, while authenticated deployments need Firebase Auth, Firestore replica sync, and FCM. Committing environment configuration violates the project rule against checked-in secrets and makes three flavors harder to manage.

## Decision

Keep Firebase disabled by default. When enabled, the `FirebaseBootstrap` accepts either a complete set of non-secret compile-time Firebase identifiers or a native default application. Android conditionally applies the Google services Gradle plugin only when a flavor-specific `google-services.json` file is present. Configuration files and generated FlutterFire options remain ignored.

## Consequences

A fresh clone runs with working fake adapters and no Firebase credentials. Staging and production can opt into real adapters without changing feature code, but each Firebase-enabled flavor must provide complete configuration and Google OAuth/FCM platform setup. Drift remains the authoritative local store regardless of this setting.
