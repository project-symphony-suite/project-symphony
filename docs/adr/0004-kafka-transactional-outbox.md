# ADR-0004: Kafka + Transactional Outbox for Domain Events

- **Status:** Accepted (approved by user, 2026-12-20)
- **Date:** 2026-12-20

## Context

Services must publish domain events reliably for search indexing, notifications, analytics, and workflow coordination. Publishing directly after DB commit can lose events; publishing before commit can emit phantom events.

## Decision

Use Apache Kafka as the primary domain-event backbone and the transactional outbox pattern for producers.

- Domain state change and outbox record are written in the same DB transaction.
- A publisher relay publishes outbox records to Kafka.
- Consumers are idempotent and handle at-least-once delivery.

## Alternatives

1. Direct publish to Kafka without outbox.
1. RabbitMQ-only for all domain events.
1. Database polling without outbox table.

## Consequences

### Positive

- Prevents common event-loss/phantom-event failures.
- Supports replay and multiple consumers.
- Fits event-driven learning goals.

### Negative

- More moving parts.
- Operational complexity (topics, lag, schema evolution).

## Mitigations

- Start with clear topic/schema conventions.
- Add consumer lag/DLQ metrics.
- Use small local Kafka setup (KRaft).
