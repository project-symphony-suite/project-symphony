# ADR-0001: Polyglot Microservices Architecture

- **Status:** Accepted (approved by user, 2026-12-20)
- **Date:** 2026-12-20
- **Deciders:** User (architect), AI engineering assistant

## Context

Project Symphony is a learning laboratory for real-world backend engineering. The domain includes I/O-heavy APIs, transactional workflows, low-latency matching, high-throughput location ingestion, search, and analytics. A single language would simplify operations but would reduce learning about workload-driven technology selection.

## Decision

Use a polyglot microservices architecture with an exact initial service-to-language mapping:

- API Gateway: TypeScript / Node.js
- Identity Service: Go
- Booking Service: Java / Kotlin
- Payment Service: Java / Kotlin
- Search Service: Python
- Matching Service: Go
- Location Service: Rust
- Notification Service: TypeScript / Node.js
- Analytics Service: Python

Language changes require a new/updated ADR and explicit user approval.

## Alternatives Considered

1. Single language (Go/TypeScript/Java only).
1. Polyglot but different mapping.
1. Monolith first.

## Consequences

### Positive

- Matches languages to workload characteristics.
- Exposes real trade-offs in tooling, typing, performance, and operations.
- Encourages explicit contracts and boundaries.

### Negative

- Higher operational and tooling complexity.
- Harder local setup and CI.
- Requires discipline to avoid inconsistent standards.

## Mitigations

- Strict per-language quality gates.
- Monorepo with shared contracts/docs.
- Small service scope and clear ownership.
- No language change without ADR.
