# ADR 0006: Use Drift runtime APIs without generated tables

- Status: Accepted
- Date: 2026-07-31

## Context

The project mandates Riverpod 2 with `riverpod_generator`. The currently resolvable Riverpod 2 generator uses Build 2.x, while current `drift_dev` requires Build 3.x. These generator constraints cannot coexist in one package graph. Downgrading the runtime Drift package would either retain the same `source_gen` conflict or give up current SQLite/runtime fixes.

## Decision

Keep current `drift` and `drift_flutter` for the offline-first local store, but implement the small initial schema through Drift's supported `DatabaseConnection`, `DatabaseConnectionUser`, and parameterized custom SQL APIs. `AppDatabase` owns schema creation, migrations, transactions, and change notifications; feature-specific data sources expose typed DTOs and never leak raw rows beyond the data layer.

Freezed and `json_serializable` remain enabled for data-transfer models. Riverpod continues to use its mandated generator. Generated Drift tables can be reconsidered only when the project upgrades to a mutually compatible Riverpod/Build toolchain.

## Consequences

The team retains current, maintained Drift runtime support and a resolvable build. Raw SQL is isolated in `core/database` and feature data sources, is fully parameterized, and has repository tests. The trade-off is that schema column checking occurs in tests rather than at Drift code generation time.