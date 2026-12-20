# ADR-0005: Saga for Booking-Payment Consistency

- **Status:** Accepted (approved by user, 2026-12-20)
- **Date:** 2026-12-20

## Context

Booking and Payment are separate services with separate databases. A booking confirmation depends on payment outcome. Distributed ACID/2PC across services would couple availability and complexity.

## Decision

Use a saga for booking-payment workflow.

- Booking creates local transaction (`PENDING_PAYMENT`) and emits event.
- Payment processes and emits outcome event.
- Booking confirms on success; compensates (cancel/expire/release inventory) on failure/timeout.
- All steps are idempotent and state-machine driven.

## Alternatives

1. Two-phase commit across services.
1. Single service for booking+payment.
1. Synchronous chain with no compensation.

## Consequences

### Positive

- Avoids distributed locking/2PC fragility.
- Makes failure/compensation explicit.
- Preserves service autonomy.

### Negative

- Eventual consistency.
- More states and edge cases.

## Mitigations

- Explicit state machine.
- Idempotency keys and dedupe.
- Timeout/reconciliation jobs.
- Failure experiments and traces.
