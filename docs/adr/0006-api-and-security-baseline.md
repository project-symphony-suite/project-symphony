# ADR-0006: API and Security Baseline

- **Status:** Accepted (approved by user, 2026-12-20)
- **Date:** 2026-12-20

## Context

Polyglot services need consistent external interfaces and a security baseline before implementation.

## Decision

Adopt the following baseline:

- External APIs: REST + OpenAPI (`/v1` versioning).
- Internal low-latency/typed calls: selective gRPC + Protobuf.
- Events: versioned schemas (JSON Schema/Avro/Protobuf finalized during Phase 5; default JSON Schema initially).
- Auth: OAuth2/OIDC-style flow, short-lived JWT access tokens, refresh token rotation.
- Authorization: RBAC + resource-level ABAC in services.
- No secrets in git; secret manager/KMS in cloud.

## Alternatives

1. GraphQL-first external API.
1. gRPC-only.
1. Session-only auth.

## Consequences

### Positive

- Simple, interoperable baseline.
- Good learning coverage across REST/gRPC/events.
- Clear security model.

### Negative

- More contract maintenance.
- JWT revocation/rotation complexity.

## Mitigations

- Contract linting and review.
- Token expiry/rotation rules.
- Service-side authorization tests.
