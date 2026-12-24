# Project Symphony

Project Symphony is a polyglot, production-grade distributed systems laboratory. It models a platform that combines accommodation booking and ride-hailing capabilities to teach the full lifecycle of modern backend engineering: design, implementation, communication, data, reliability, security, infrastructure, deployment, observability, and operations.

## Status

Phases 1–6 and quality hardening (6.1) are complete. [Phase 7](docs/TODO.md#phase-7--security-architecture) awaits owner approval. Read the [security baseline](docs/SECURITY.md) before proposing changes.

The nine services now include persistent stores, Kafka outboxes, RabbitMQ dispatch and the [Booking and Payment saga](docs/SAGA.md). Use the service READMEs for current APIs and local dependencies.

Read the [Phase 7 handoff](docs/PHASE_7_HANDOFF.md) for the verified baseline and first review steps.

## Goals

- Build independently deployable services in multiple languages, chosen for workload fit.
- Demonstrate synchronous and asynchronous communication, data ownership, and distributed consistency patterns.
- Practice production concerns: security, observability, resilience, CI/CD, Kubernetes, Terraform, AWS, and cost awareness.
- Use the system as a learning lab: every component must be explainable, operable, and debuggable.

## Repository Model (Hybrid — ADR-0009, A-004)

- **This platform repo (`project-symphony`)**: canonical docs/ADRs/roadmap/TODO, shared contracts, infrastructure, cross-service testing, platform workflows/standards.
- **Per-service repos (separate GitHub repos under [`project-symphony-suite`](https://github.com/project-symphony-suite))**: [`api-gateway`](https://github.com/project-symphony-suite/api-gateway), [`identity-service`](https://github.com/project-symphony-suite/identity-service), [`booking-service`](https://github.com/project-symphony-suite/booking-service), [`payment-service`](https://github.com/project-symphony-suite/payment-service), [`search-service`](https://github.com/project-symphony-suite/search-service), [`matching-service`](https://github.com/project-symphony-suite/matching-service), [`location-service`](https://github.com/project-symphony-suite/location-service), [`notification-service`](https://github.com/project-symphony-suite/notification-service), and [`analytics-service`](https://github.com/project-symphony-suite/analytics-service). Each service is developed, built, tested, versioned, and deployed independently.

This keeps service delivery independent while preserving a single source of truth for architecture/contracts/governance.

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
- `docs/DATABASE_MIGRATIONS.md` — shared SQL migration conventions and service commands
- `docs/COMMUNICATION.md` — sync/async patterns and contracts
- `docs/SECURITY.md` — security boundaries and controls
- `docs/INFRASTRUCTURE.md` — local/cloud infrastructure design
- `docs/DEPLOYMENT.md` — deployment strategy
- `docs/OBSERVABILITY.md` — logs, metrics, traces, SLOs
- `docs/DISASTER_RECOVERY.md` — backup, RTO/RPO, failure response
- `docs/COST_MODEL.md` — local resource needs and cloud cost estimate
- `docs/QUALITY_STANDARDS.md` — local quality gates (before CI/CD)
- `docs/ADAPTER_PATTERNS.md` — reusable polyglot port/adapter guidance and current service examples
- `docs/LOCAL_DEVELOPMENT.md` — Compose profiles, endpoints, verification, and troubleshooting
- `docs/adr/` — Architecture Decision Records (incl. port/adapter no-vendor-lock-in rule)
- `docs/diagrams/` — Mermaid diagrams

## Working Principles

- Strict typing and static analysis in every language.
- Human-readable, simple, maintainable code (Clean Code/SOLID pragmatically applied).
- No unnecessary comments; code and docs carry intent.
- No silent technology or language changes; use ADRs.
- No paid cloud resources or public exposure without explicit approval.
- No task marked complete without implementation, verification, documentation, and understanding.

## Local Quality Commands

For the [runtime safety checks](docs/RUNTIME_SAFETY.md), install uv 0.12.8 and use Node.js 22 for Pyright. Run `uv sync --locked` to reproduce the Python environment.

The platform repo has local quality gates configured (Phase 2.1.2); checks require the documented tools to be installed. Use these commands from the repo root:

```bash
make help       # list commands
make hooks      # install git hooks (core.hooksPath=.githooks)
make check      # run all local quality gates (non-zero on failure)
make fmt        # auto-format supported files
make fmt-check  # verify formatting
make lint       # shell/YAML/Python/repo hygiene checks
make typecheck  # static/type checks baseline
make test       # tests (platform baseline)
make build      # build/validation
make scan       # secret scan (gitleaks)
```

Project quality tool baseline: `ruff 0.17.8`, `mdformat 1.0.0`, `yamllint 1.38.0`, `shellcheck 0.12.0`, `gitleaks 8.30.1`. Each service repo will implement the same command contract with its language-specific strict toolchain.

## Local infrastructure

See [docs/LOCAL_DEVELOPMENT.md](docs/LOCAL_DEVELOPMENT.md) for `make up-core`, `make up`, `make up-full`, health checks, endpoints, and cleanup. Docker Compose configuration is validated with `make infra-check`; live health verification requires Docker Engine.
