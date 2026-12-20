# ADR-0008: External Integrations via Port/Adapter (No Vendor Lock-In)

- **Status:** Accepted (approved by user, 2026-12-20)
- **Date:** 2026-12-20

## Context

Project Symphony integrates with external systems (simulated payment gateway, email/SMS/push providers, maps/geocoding, object storage). Direct use of vendor SDKs inside domain/application logic causes vendor lock-in, makes testing harder, and leaks provider-specific concepts into core business rules.

## Decision

All external integrations must use a **port/adapter (hexagonal / socket-adapter) boundary**.

- **Port:** an interface/contract owned by the service, expressed in domain terms.
- **Adapter:** provider-specific implementation (simulator or real vendor) that implements the port.
- **Composition root:** selects adapter via configuration/DI.
- **Simulators:** implemented as adapters, not special cases in domain logic.

Rules:

- No vendor SDK imports/types in domain/application layers.
- Provider payloads mapped at adapter boundary.
- Timeouts/retries/circuit breakers/idempotency/error translation handled at boundary.
- Every adapter must pass the same port contract tests.
- Swapping providers requires new adapter + config change, not domain rewrite.

## Alternatives Considered

1. Direct SDK calls in services.
1. Shared vendor wrapper library without domain ports.
1. Gateway-only integration for everything.

## Consequences

### Positive

- No vendor lock-in.
- Domain remains testable and provider-neutral.
- Simulators and real providers are swappable.
- Clear boundary for reliability/security policies.

### Negative

- Slight upfront abstraction cost.
- Requires discipline to prevent SDK leakage.

## Mitigations

- Standard port/adapter template per language.
- Contract tests for every adapter.
- Code review/checks for forbidden vendor imports in domain packages.
