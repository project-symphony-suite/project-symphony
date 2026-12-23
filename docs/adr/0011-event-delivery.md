# ADR-0011 — Versioned Kafka events and RabbitMQ dispatch

**Status** — Accepted for the user-approved Phase 5 scope.

## Context

Booking and Payment need independent database commits. Search, Analytics and Notification need independent replay positions. A notification also needs bounded redelivery when a simulator fails.

## Decision

Apply ADR-0004 with the [v1 JSON Schema](../../contracts/events/README.md). Write each fact into an outbox in the domain transaction. Mark publication only after Kafka acknowledges it. A crash in between can repeat an event, so each read model handles duplicates. The search projection tracks booking state separately from the listing catalog. Booking creation alone says nothing about available inventory.

Use independent Kafka groups and RabbitMQ for dispatch. The Notification database owns durable deduplication and delivery state. Keep provider calls behind simulator ports. The booking and payment state machines remain independent until Phase 6.

## Alternatives and consequences

A direct dual write can lose a committed fact. One shared consumer group would distribute records among services and prevent fan-out. Redis Streams would reduce local infrastructure but would require separate retry scheduling and dead-letter conventions. RabbitMQ introduces a broker and another acknowledgement boundary. Use stable event IDs, publisher confirmations and bounded retries. Operators need to monitor unpublished rows, consumer lag and dead-letter queues. JSON Schema is readable across the three languages and requires explicit compatibility checks as versions evolve.
