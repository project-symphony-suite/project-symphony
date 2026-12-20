# Project Symphony

Project Symphony is a polyglot, production-grade distributed systems laboratory. It models a platform that combines accommodation booking and ride-hailing capabilities to teach the full lifecycle of modern backend engineering: design, implementation, communication, data, reliability, security, infrastructure, deployment, observability, and operations.

## Status

**Phase:** 1 — Architecture and System Design (approved 2026-12-20). Next: Phase 2 (local dev + quality enforcement) before any service implementation.  
**Application code:** Not started (by design). This repository currently contains architecture, roadmap, and governance artifacts only.

## Goals

- Build independently deployable services in multiple languages, chosen for workload fit.
- Demonstrate synchronous and asynchronous communication, data ownership, and distributed consistency patterns.
- Practice production concerns: security, observability, resilience, CI/CD, Kubernetes, Terraform, AWS, and cost awareness.
- Use the system as a learning lab: every component must be explainable, operable, and debuggable.

## Canonical Repository Structure

```
project-symphony/
├── README.md
├── docs/                    # Architecture, roadmap, ADRs, diagrams, learning notes
├── services/                # Independently deployable polyglot services (created per phase)
├── infrastructure/          # Docker, Kubernetes, Terraform, monitoring, networking, security
├── contracts/               # OpenAPI, Protobuf, event schemas
├── testing/                 # Integration, contract, load, chaos tests
└── .github/workflows/       # CI/CD pipelines
```

Directories are populated as their corresponding phase begins. No empty placeholder trees are created just to satisfy structure.

## Initial Service-to-Language Mapping (Locked unless ADR-approved)

| Service | Language | Primary Rationale |
|---|---|---|
| API Gateway | TypeScript / Node.js | I/O-heavy API orchestration |
| Identity Service | Go | Lightweight concurrency and simple deployment |
| Booking Service | Java / Kotlin | Strong transactional domain modelling |
| Payment Service | Java / Kotlin | Financial workflow and mature ecosystem |
| Search Service | Python | Search, ranking and data ecosystem |
| Matching Service | Go | Concurrent, latency-sensitive processing |
| Location Service | Rust | Performance and memory safety |
| Notification Service | TypeScript / Node.js | I/O-heavy asynchronous processing |
| Analytics Service | Python | Data processing and analytical ecosystem |

## Key Documents

- `docs/ROADMAP.md` — phase-wise execution plan
- `docs/TODO.md` — single source of truth for progress
- `docs/ARCHITECTURE.md` — target system architecture
- `docs/SERVICE_CATALOG.md` — service boundaries, ownership, APIs
- `docs/TECHNOLOGY_DECISIONS.md` — technology selection matrix
- `docs/DATA_ARCHITECTURE.md` — data ownership and storage decisions
- `docs/COMMUNICATION.md` — sync/async patterns and contracts
- `docs/SECURITY.md` — security boundaries and controls
- `docs/INFRASTRUCTURE.md` — local/cloud infrastructure design
- `docs/DEPLOYMENT.md` — deployment strategy
- `docs/OBSERVABILITY.md` — logs, metrics, traces, SLOs
- `docs/DISASTER_RECOVERY.md` — backup, RTO/RPO, failure response
- `docs/COST_MODEL.md` — local resource needs and cloud cost estimate
- `docs/QUALITY_STANDARDS.md` — local quality gates (before CI/CD)
- `docs/adr/` — Architecture Decision Records (incl. port/adapter no-vendor-lock-in rule)
- `docs/diagrams/` — Mermaid diagrams

## Working Principles

- Strict typing and static analysis in every language.
- Human-readable, simple, maintainable code (Clean Code/SOLID pragmatically applied).
- No unnecessary comments; code and docs carry intent.
- No silent technology or language changes; use ADRs.
- No paid cloud resources or public exposure without explicit approval.
- No task marked complete without implementation, verification, documentation, and understanding.

## Next Step

Review the Phase 1 architecture artifacts in `docs/` and provide explicit approval before any service implementation begins.
