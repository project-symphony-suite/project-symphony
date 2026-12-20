# ADR-0007: Local-First Infrastructure Progression

- **Status:** Accepted (approved by user, 2026-12-20)
- **Date:** 2026-12-20

## Context

The project must teach infrastructure hands-on while avoiding early cloud cost and complexity.

## Decision

Use a local-first progression:

1. Docker + Docker Compose for dependencies and services.
1. Local Kubernetes (kind/minikube).
1. Terraform.
1. AWS production-like deployment (only with explicit approval).

No paid cloud resources, public exposure, or destructive infra actions without explicit approval.

## Alternatives

1. Cloud-first from day one.
1. Local-only with no cloud.
1. Serverless-first.

## Consequences

### Positive

- Faster feedback and safer learning.
- Cost control.
- Builds intuition before cloud abstraction.

### Negative

- Local environment differs from AWS in some behaviors.
- High local resource usage for full stack.

## Mitigations

- Compose profiles and resource limits.
- Document local-vs-cloud differences.
- Explicit cost/cleanup gates before cloud.
