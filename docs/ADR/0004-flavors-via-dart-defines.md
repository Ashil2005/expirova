# ADR 0004: Flavors via Android variants and Dart defines

- Status: Accepted
- Date: 2026-07-31

## Context

The app needs dev, staging, and prod deployments without committing service secrets or creating divergent source trees.

## Decision

Define Android product flavors for `dev`, `staging`, and `prod`, then select runtime configuration only through `--dart-define` values. `AppEnvironment` applies safe endpoint defaults and disables network logging in production.

## Consequences

The same app binary source can target every environment, and CI can inject non-secret endpoints. Secrets remain outside source control and belong in local environment configuration or CI secret stores.