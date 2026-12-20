# ADR-0003: Database Per Service

- **Status:** Accepted (approved by user, 2026-12-20)
- **Date:** 2026-12-20

## Context

Microservices require clear ownership and independent evolution. Shared databases create hidden coupling and unsafe schema changes.

## Decision

Adopt database-per-service ownership.

- Each service owns its schema and migrations.
- No direct cross-service table reads/writes.
- Cross-service data access via APIs or events.
- Local dev may share physical DB engines but must keep separate logical DBs/credentials.

## Alternatives

1. Single shared PostgreSQL schema for all services.
1. Shared DB with read-only replicas per service.

## Consequences

### Positive

- Clear ownership and safer evolution.
- Supports polyglot persistence.
- Enables independent scaling and failure isolation.

### Negative

- No cross-service joins.
- Requires sagas/events for consistency.
- More operational overhead.

## Mitigations

- Transactional outbox and idempotent consumers.
- Read models for search/analytics.
- Explicit contracts and data lifecycle rules.
