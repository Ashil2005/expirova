# ADR 0001: Feature-first Clean Architecture

- Status: Accepted
- Date: 2026-07-31

## Context

Expiro will be extended by four students over five months. Product changes should stay local to a feature while cross-cutting contracts remain stable and testable.

## Decision

Organize application code under `lib/features/<feature>/{domain,data,presentation}`. Keep reusable configuration, routing, theming, result/error primitives, and service contracts in `lib/core`. Domain code must remain pure Dart and cannot import Flutter or external packages.

## Consequences

Feature ownership is visible in the filesystem, dependencies flow inward, and unit tests can exercise domain behavior without platform bindings. New feature code may not bypass a domain repository contract to access a data source directly.