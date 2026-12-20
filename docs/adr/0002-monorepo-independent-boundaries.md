# ADR-0002: Monorepo with Independent Service Boundaries

- **Status:** Superseded by ADR-0009 (user-approved, 2026-12-20)
- **Date:** 2026-12-20

## Context

The project has multiple services, shared contracts, and shared infrastructure. We need a structure that supports learning and coordination without coupling deployments.

## Decision

Use a monorepo (`project-symphony/`) with independent service boundaries:

- each service has its own build/test/config/Dockerfile;
- shared contracts live under `contracts/`;
- infrastructure and docs are centralized;
- CI uses path-aware workflows.

## Alternatives

1. Polyrepo per service.
1. Single monolith repo with no service boundaries.

## Consequences

### Positive

- Easier cross-service refactors and contract visibility.
- Single place for docs/ADRs/TODO.
- Simpler onboarding for learning.

### Negative

- Risk of accidental coupling.
- CI can become noisy without path filters.

## Mitigations

- Enforce service ownership rules.
- No cross-service DB access.
- Independent build/test commands and deploy manifests.
