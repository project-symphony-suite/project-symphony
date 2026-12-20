# ADR-0009: Hybrid Platform Repo + Per-Service Repositories

- **Status:** Accepted (approved by user, 2026-12-20)
- **Date:** 2026-12-20
- **Supersedes:** ADR-0002

## Context

ADR-0002 selected a monorepo to coordinate docs/contracts/tooling. The user clarified an operational requirement: development, build, and deployment must happen independently for all services, and each service should live on GitHub as its own repository to avoid monorepo coupling/hurdles.

## Decision

Adopt a **hybrid** repository model:

- **Platform repo (`project-symphony`)**: authoritative governance and shared platform assets.

  - Contains: `docs/` (constitution, ADRs, roadmap, TODO, architecture, standards), `contracts/` (OpenAPI/protobuf/event schemas), `infrastructure/` (Docker/K8s/Terraform/monitoring/networking/security), `testing/` (cross-service integration/contract/load/chaos), `.github/` platform workflows/templates.
  - Owns: architecture decisions, contracts, cross-service test suites, infrastructure, release standards.

- **Service repos (one per deployable service)**: independent development/build/deploy units.

  - `api-gateway`, `identity-service`, `booking-service`, `payment-service`, `search-service`, `matching-service`, `location-service`, `notification-service`, `analytics-service`.
  - Each contains: source, tests, Dockerfile, service CI/CD, README, migrations/config, quality checks.
  - Each service has independent versioning, CI pipeline, container image build, and deployment.

## Rules

- No shared runtime code between services; only versioned contracts.
- Contracts are published/versioned from the platform repo (or pinned by version/tag); breaking changes require ADR + compatibility plan.
- Each service repo must implement the same quality gate contract (`fmt/lint/typecheck/test/build/scan/check`) and reuse standards from `docs/QUALITY_STANDARDS.md`.
- Cross-service integration/contract tests live in platform repo `testing/` and run against service image/version matrix.
- Service repos may use GitHub Actions independently; platform repo orchestrates cross-service/environment workflows.
- External integrations remain socket/adapter (port/adapter) per ADR-0008.

## Alternatives Considered

1. Monorepo only (ADR-0002) — rejected for this project due to desired repo-level independence.
1. Pure polyrepo with no platform repo — rejected; loses single source of truth for contracts/docs/governance.

## Consequences

### Positive

- Independent development/build/deploy/release per service.
- Clear repo ownership and blast-radius boundaries.
- Natural fit for GitHub per-service pipelines and permissions.

### Negative

- Contract/version coordination overhead.
- Cross-repo change choreography for breaking contract changes.
- Need discipline for shared standards.

## Mitigations

- Versioned contracts + compatibility rules.
- Platform repo as source of truth.
- Service templates/checklists for quality and CI.
- Contract tests in platform repo before promoting service versions.
