# Project Symphony — TODO (Single Source of Truth)

**Rule:** No task is marked `[x]` unless implementation (if applicable), tests/checks, verification, documentation, and learning review are complete.\
**Statuses:** Not Started | In Progress | Blocked | Completed

______________________________________________________________________

## Phase 1 — Architecture and System Design

### Milestone 1.1 — Constitution and Governance

**Status:** In Progress

#### Epic 1.1.1 — Master Constitution

- [x] Task: Create authoritative `docs/MASTER_CONSTITUTION.md` consolidating full requirements.
  - Why: Single enforceable source for architecture, standards, protocols, and gates.
  - Depends on: User-provided master prompt + amendments.
  - Expected result: Complete constitution with no compressed sections.
  - Verification: Manual review against prompt; amendment log present.
  - Learning: How governance prevents architectural drift.
  - Subtasks:
    - [x] Restore full role/learning/domain requirements.
    - [x] Restore full architectural layers A-P.
    - [x] Expand engineering standards (strict typing, readability, CI enforcement).
    - [x] Preserve exact polyglot mapping.
    - [x] Preserve canonical repo structure.
    - [x] Preserve full TODO/teaching/infrastructure/failure/approval protocols.
    - [x] Add amendment protocol and non-brevity rule.

#### Epic 1.1.2 — Core Planning Docs

- [x] Task: Create `README.md`, `ROADMAP.md`, `GLOSSARY.md`.
  - Why: Entry point, execution sequence, shared vocabulary.
  - Depends on: Constitution.
  - Expected result: Docs exist and align with constitution.
  - Verification: Cross-check phase names/gates/structure.
  - Learning: How to structure a technical program.

### Milestone 1.2 — Target Architecture

**Status:** In Progress

#### Epic 1.2.1 — System & Service Architecture

- [x] Task: Create `docs/ARCHITECTURE.md`.

  - Why: Defines system context, boundaries, flows, deployment topology.
  - Depends on: 1.1.1.
  - Expected result: Clear target architecture with approval gate.
  - Verification: Review against domain requirements and layer coverage.
  - Learning: How to reason about distributed system decomposition.
  - Subtasks:
    - [x] Define system context and actors.
    - [x] Define bounded contexts and service boundaries.
    - [x] Define key booking/ride flows.
    - [x] Define cross-cutting concerns and non-goals.

- [x] Task: Create `docs/SERVICE_CATALOG.md`.

  - Why: Explicit ownership prevents ambiguous responsibilities.
  - Depends on: 1.2.1 architecture.
  - Expected result: Per-service responsibility, APIs, data, dependencies.
  - Verification: Every mandatory service listed with no overlapping ownership.
  - Learning: Service ownership and boundary design.

#### Epic 1.2.2 — Technology and Contracts Strategy

- [x] Task: Create `docs/TECHNOLOGY_DECISIONS.md`.

  - Why: Make technology choices explicit and defensible.
  - Depends on: 1.2.1.
  - Expected result: Selection matrix with trade-offs and rejected/deferred items.
  - Verification: All mandatory languages present; no silent changes.
  - Learning: Workload-driven technology selection.

- [x] Task: Create `docs/COMMUNICATION.md`.

  - Why: Define sync/async patterns, event catalog, reliability rules.
  - Depends on: 1.2.1.
  - Expected result: Interaction matrix and contract rules.
  - Verification: Includes REST/gRPC/WS/Kafka/RabbitMQ patterns and failure handling.
  - Learning: Choosing communication patterns by consistency/latency needs.

- [x] Task: Create `docs/DATA_ARCHITECTURE.md`.

  - Why: Define data ownership and consistency mechanisms.
  - Depends on: 1.2.1.
  - Expected result: Store matrix, per-service schemas (planned), outbox/saga/idempotency rules.
  - Verification: Database-per-service and source-of-truth rules explicit.
  - Learning: Polyglot persistence and consistency trade-offs.

### Milestone 1.3 — Infrastructure, Security, Ops, Cost

**Status:** In Progress

#### Epic 1.3.1 — Infra/Security/Deployment/Observability/DR

- [x] Task: Create `docs/INFRASTRUCTURE.md`.

  - Why: Define local-to-AWS infrastructure path and network design.
  - Depends on: 1.2.1.
  - Expected result: Environment map, local stack, AWS target, Terraform structure, risks.
  - Verification: Includes VPC/subnets/SG/IAM/K8s/cost controls and approval gates.
  - Learning: Infrastructure layering and network boundaries.

- [x] Task: Create `docs/SECURITY.md`.

  - Why: Define trust boundaries and controls before implementation.
  - Depends on: 1.2.1, 1.3.1.
  - Expected result: AuthN/AuthZ, secrets, data protection, app/infra security, SDLC controls.
  - Verification: Covers JWT/RBAC/ABAC/mTLS/secrets/encryption/audit/OWASP.
  - Learning: Defense-in-depth design.

- [x] Task: Create `docs/DEPLOYMENT.md`.

  - Why: Define release/rollback strategy.
  - Depends on: 1.3.1.
  - Expected result: CI/CD, promotion, K8s deployment, rollback rules.
  - Verification: Includes rolling/blue-green/canary and migration safety.
  - Learning: Safe delivery and rollback.

- [x] Task: Create `docs/OBSERVABILITY.md`.

  - Why: Define how system behavior will be measured/debugged.
  - Depends on: 1.2.1.
  - Expected result: logs/metrics/traces standards, dashboards, alerts, SLOs.
  - Verification: Includes RED/USE/SLI/SLO/correlation IDs.
  - Learning: Making distributed systems diagnosable.

- [x] Task: Create `docs/DISASTER_RECOVERY.md`.

  - Why: Define backup/restore/failure response before production-like operations.
  - Depends on: 1.3.1, DATA_ARCHITECTURE.
  - Expected result: RTO/RPO, backup strategy, drills, runbook minimum.
  - Verification: Includes restore and replay drills.
  - Learning: Designing for recovery, not just uptime.

- [x] Task: Create `docs/COST_MODEL.md`.

  - Why: Prevent resource/cost surprises.
  - Depends on: 1.3.1.
  - Expected result: Local resource requirements and high-level AWS estimate.
  - Verification: Includes cost risks and cleanup checklist.
  - Learning: Cost-aware architecture.

### Milestone 1.4 — Diagrams and ADRs

**Status:** In Progress

#### Epic 1.4.1 — Architecture Diagrams

- [x] Task: Create initial Mermaid diagrams in `docs/diagrams/`.
  - Why: Visualize boundaries, flows, and infrastructure.
  - Depends on: architecture docs.
  - Expected result: system context, container, booking flow, ride flow, infra diagrams.
  - Verification: Diagrams match docs and service names.
  - Learning: Communicating architecture clearly.
  - Subtasks:
    - [x] `system-context.mmd`
    - [x] `container-architecture.mmd`
    - [x] `booking-saga-flow.mmd`
    - [x] `ride-matching-flow.mmd`
    - [x] `infrastructure-network.mmd`

#### Epic 1.4.2 — Initial ADRs

- [x] Task: Create initial ADRs in `docs/adr/`.
  - Why: Record key decisions and trade-offs.
  - Depends on: architecture docs.
  - Expected result: ADRs for polyglot, monorepo, DB-per-service, Kafka/outbox, saga, auth, local-first.
  - Verification: Each ADR has context/decision/alternatives/consequences/status.
  - Learning: Architectural decision discipline.
  - Subtasks:
    - [x] ADR-0001 polyglot microservices.
    - [x] ADR-0002 monorepo with independent service boundaries. (Superseded by ADR-0009)
    - [x] ADR-0003 database per service.
    - [x] ADR-0004 Kafka + transactional outbox for domain events.
    - [x] ADR-0005 saga for booking-payment consistency.
    - [x] ADR-0006 API/security baseline (REST/OpenAPI/JWT).
    - [x] ADR-0007 local-first infrastructure progression.
    - [x] ADR-0008 external integrations via port/adapter (no vendor lock-in).
    - [x] ADR-0009 hybrid platform repo + per-service repos (independent dev/build/deploy).

### Milestone 1.5 — Review Gate

**Status:** Completed (approved by user 2026-12-20)

- [x] Task: Present architecture package for review.

  - Why: Mandatory approval gate before implementation.
  - Depends on: Milestones 1.1-1.4.
  - Expected result: User reviews docs/diagrams/ADRs and gives explicit approval or change requests.
  - Verification: Explicit user approval recorded (user message: "Approved", 2026-12-20).
  - Learning: Architect decision-making and review discipline.

- [x] Task: Incorporate review feedback and finalize Phase 1.

  - Why: Align plan before code.
  - Depends on: Review feedback.
  - Expected result: Updated docs/ADRs/TODO.
  - Verification: Amendments A-001..A-003 marked Approved by user; A-003 port/adapter rule integrated across docs/ADRs/TODO.
  - Learning: Controlled architecture iteration.

______________________________________________________________________

## Phase 2 — Local Infrastructure and Development Environment

**Phase status:** Completed and approved (2026-12-20; user explicitly directed continuation into Phase 3).

**Phase 2 review:** Exit criteria passed: all core/full/observability services healthy; per-service PostgreSQL roles/databases and basic store connectivity checked; sample telemetry visible in Loki, Prometheus, and Tempo; local quality gates passed; malformed YAML was blocked by pre-commit; resource snapshot and local image/volume usage documented. Learning review: profiles let the local lab trade breadth for resource use, and one PostgreSQL engine can serve isolated service databases and roles during development.

> **Repo model (A-004/ADR-0009):** Platform repo = docs/contracts/infra/testing. Each service gets its own GitHub repo at implementation time; do not add service runtime code into platform repo.

### Milestone 2.1 — Local Platform Bootstrap

**Status:** Completed (2026-12-20; quality gates, hook enforcement, and core/full Compose health and connectivity verified)
**Depends on:** Phase 1 approval.

#### Epic 2.1.1 — Developer Workflow Foundation

- [x] Task: Create local dev conventions (`.editorconfig`, `.gitignore`, `.env.example`, Makefile/task runner).
  - Why: Reproducible, safe local workflow.
  - Depends on: Phase 1 approval.
  - Expected result: Standard commands for up/down/logs/test/clean.
  - Verification: Fresh clone instructions work.
  - Learning: Developer experience and reproducibility.
  - Subtasks:
    - [x] Define env var conventions and secret handling.
    - [x] Add `make up`, `make down`, `make logs`, `make test`, `make clean`.
    - [x] Document local prerequisites.

#### Epic 2.1.2 — Local Engineering Quality Enforcement (Before CI/CD)

**Status:** Completed (2026-12-20; `make check` passes with the documented tool versions; installed pre-commit hook was verified to block malformed YAML).

- [x] Task: Establish repository-wide local quality enforcement before first service implementation.
  - Why: Engineering standards must be enforced immediately, not deferred to GitHub Actions.
  - Depends on: 2.1.1, Phase 1 approval.
  - Expected result: Local formatting/lint/type/static/test/build/scan hooks and commands work across services.
  - Verification: Intentional violation fails with non-zero exit; compliant checks pass; commands documented.
  - Learning: Shift-left quality gates and fast feedback.
  - Subtasks:
    - [x] Create `docs/QUALITY_STANDARDS.md` (tooling, config, commands, hooks, verification, CI-compatibility).
    - [x] Configure per-language formatters/linters/static analyzers/strict type checkers.
    - [x] Configure unit test and integration-test infrastructure conventions.
    - [x] Create consistent per-service quality commands (`fmt`, `lint`, `typecheck`, `test`, `build`, `check`).
    - [x] Create repo-level commands for affected/all services (non-zero on failure).
    - [x] Configure and install Git hooks (pre-commit/pre-push as appropriate) without bypass policy.
    - [x] Verify local dependency/secret scanning where practical (secret scan passes; dependency manifests are deferred to service repos).
    - [x] Pin and verify toolchain/dependency versions where appropriate (platform tool versions are documented and installed; service pins belong in their repos).
    - [x] Ensure every service README documents dev/test/quality commands.
    - [x] Add agent rule: run relevant checks after generating/modifying code; no task complete until checks pass.

#### Epic 2.1.3 — Docker Compose Core Dependencies

- [x] Task: Implement Compose stack for core data dependencies.
  - Status: Completed (2026-12-20; all core and full-profile services healthy; PostgreSQL per-service DB/user, Redis, Kafka, RabbitMQ, ClickHouse, OpenSearch, and MinIO connectivity/smoke checks passed).
  - Why: Services need local DB/cache/broker/storage.
  - Depends on: 2.1.1, 2.1.2.
  - Expected result: PostgreSQL, Redis, Kafka, RabbitMQ, OpenSearch, ClickHouse, MinIO running.
  - Verification: Health checks pass; basic connectivity tests.
  - Learning: Container networking, ports, volumes, health checks.
  - Subtasks:
    - [x] PostgreSQL with separate databases and users per service.
    - [x] Redis with persistence config for learning.
    - [x] Kafka (KRaft) + UI.
    - [x] RabbitMQ + management UI.
    - [x] OpenSearch (+ dashboards optional/profiled).
    - [x] ClickHouse.
    - [x] MinIO.
    - [x] Named volumes and resource limits.
    - [x] Compose profiles for lean/full stack.

### Milestone 2.2 — Local Observability Stack

**Status:** Completed (2026-12-20; sample OTLP logs, metrics, and traces ingested and queried from Loki, Prometheus, and Tempo; Grafana data sources verified)

- [x] Task: Add OTEL Collector, Prometheus, Grafana, Loki, Tempo/Jaeger to local stack.
  - Status: Completed (2026-12-20; full observability profile health and sample telemetry verified).
  - Why: Observability from day one.
  - Depends on: 2.1.2.
  - Expected result: Telemetry pipeline runs locally.
  - Verification: Sample metrics/logs/traces visible.
  - Learning: Telemetry pipelines and local ops.
  - Subtasks:
    - [x] Configure OTEL Collector receivers/exporters.
    - [x] Prometheus scrape config.
    - [x] Grafana datasources/provisioning.
    - [x] Loki log ingestion.
    - [x] Tempo/Jaeger trace backend.
    - [x] Document ports and credentials (local-only).

### Milestone 2.3 — Local Infra Verification

- [x] Task: Verify local stack and document resource usage.
  - Status: Completed (2026-12-20; all 14 full-profile services healthy; resource snapshot and troubleshooting notes recorded in `docs/LOCAL_DEVELOPMENT.md`).
  - Why: Confirm lab is usable on your machine.
  - Depends on: 2.2.
  - Expected result: Resource baseline and troubleshooting notes.
  - Verification: `docker compose ps`, health endpoints, and CPU/RAM/disk snapshot recorded in `docs/LOCAL_DEVELOPMENT.md`.
  - Learning: Capacity-aware local development.

______________________________________________________________________

## Phase 3 — Polyglot Service Implementation (Foundations)

**Repository organization:** All nine service repositories and this platform repository are now owned by the [`project-symphony-suite` GitHub organization](https://github.com/project-symphony-suite), transferred 2026-12-20. Repository ownership only changes remotes and module import paths; service runtime behavior is unchanged.

### Milestone 3.0 — Cross-Service Standards

**Status:** Local quality toolchains are complete for the scaffolding checkpoint. CI-ready templates and a reusable generic adapter template remain in progress and are paused with the rest of Phase 3.
**Depends on:** Phase 2 (including Epic 2.1.2 local quality enforcement).

- [ ] Task: Apply and verify per-language quality toolchain and CI-ready templates for first services.

  - Why: Enforce constitution standards consistently from the first line of service code.
  - Depends on: Phase 2, Epic 2.1.2.
  - Expected result: Lint/format/type/test/build commands per service; local hooks pass; same commands reusable in CI.
  - Verification: Commands run locally; intentional violations fail; CI config linted when added.
  - Verification: Local command contracts, hooks, scans, and Docker builds passed for all nine service repos. CI configuration and intentional-violation checks remain future work.
  - Learning: Polyglot quality enforcement.

- [x] Subtask: Establish and verify local quality commands, hooks, dependency/secret scans, and container builds for the nine operational scaffolds.

  - Verification: All nine local checks and Docker builds passed; Java/Notification HTTP endpoint tests and Payment/Notification provider contract tests passed.

- [ ] Task: Define and enforce external-integration port/adapter template.

  - Why: Prevent vendor lock-in and keep domain logic provider-neutral.
  - Depends on: 3.0 toolchain task.
  - Expected result: Standard port/adapter folder/interface pattern, config-based adapter wiring, and contract-test pattern per language.
  - Verification: Sample port + simulator adapter + contract test passes; no vendor SDK import in domain layer. Payment and Notification provide the completed examples; the reusable pattern for each service language remains future work.
  - Learning: Hexagonal architecture and dependency inversion at integration boundaries.
  - Subtasks:
    - [x] Payment `PaymentProvider` port, simulator adapter, configuration wiring, and contract test.
    - [x] Notification email/SMS/push ports, simulator adapters, composition wiring, and contract tests.
    - [ ] Document and apply a reusable generic pattern for all service languages.

**Pause boundary:** Operational scaffolding is complete. Remaining Phase 3 domain APIs, database/event integrations, CI templates, and live external integrations are intentionally paused for a later work round.

### Milestone 3.1 — Identity Service (Go)

**Status:** Operational scaffold complete; identity domain work remains and depends on Phase 4 database conventions.

- [x] Task: Scaffold identity-service with strict tooling, health endpoints, config, and Dockerfile.

  - Why: Foundation for auth and user ownership.
  - Depends on: 3.0.
  - Expected result: Runnable Go service skeleton.
  - Verification: `make check` passes (gofmt, golangci-lint, `go vet`, compile checks, race-enabled tests, build, govulncheck, and Gitleaks); Docker image build passes; pre-commit hook blocks malformed Go formatting; `/health`, `/ready`, and `/metrics` return HTTP 200 with `X-Request-ID`.
  - Learning: The scaffold validates runtime config and gives the process health, readiness, structured logs, and a metrics endpoint. Readiness is process-only until dependencies are wired in Phase 4; no identity domain, credentials, tokens, or persistence are implemented.
  - Repository: [`project-symphony-suite/identity-service`](https://github.com/project-symphony-suite/identity-service); local checkout: `/Users/chandrabhan/Documents/Codex/service-repos/identity-service`; commits `3d08f1a`, `8dd3676`.
  - Subtasks:
    - [x] Module/init structure.
    - [x] Config loading/validation.
    - [x] `/health`, `/ready`, `/metrics` endpoints.
    - [x] Structured logging + correlation ID middleware.
    - [x] Dockerfile multi-stage.
    - [x] README.

- [ ] Task: Implement basic identity domain (register/login/profile) with PostgreSQL.

  - Why: Core auth/user flows.
  - Depends on: 3.1 scaffold, Phase 4 DB conventions.
  - Expected result: Basic JWT auth flow works.
  - Verification: Unit/integration tests; manual API calls.
  - Learning: Password hashing, token lifecycle, auth boundaries.

### Milestone 3.2 — API Gateway (TypeScript/Node.js)

- [x] Task: Scaffold gateway with strict TS config and runtime validation.

  - Why: Single entry point and policy enforcement.
  - Depends on: 3.0.
  - Expected result: Runnable TS gateway skeleton.
  - Verification: `tsc --noEmit`, lint, tests, and health checks. The full `npm run check` also passes formatting, unit and HTTP integration tests, build, npm audit, and Gitleaks; Docker image builds.
  - Learning: Strict TS in real services.
  - Subtasks:
    - [x] `tsconfig` strict flags.
    - [ ] Fastify/Express decision (ADR if needed) and setup.
    - [ ] Request validation/error handling.
    - [ ] Auth middleware (JWT verification).
    - [ ] Rate limiting with Redis.
    - [ ] Proxy/routing to identity.
  - Scaffold note: The current operational shell uses Node's standard HTTP server; no auth, Redis rate limiting, or upstream proxy behavior is wired.
  - Repository: [`project-symphony-suite/api-gateway`](https://github.com/project-symphony-suite/api-gateway); commits `cf693aa`, `18f6423`.

### Milestone 3.3 — Booking Service (Java/Kotlin)

- [x] Task: Scaffold booking-service (choose Java or Kotlin via ADR) with strict build.
  - Why: Transactional core domain.
  - Depends on: 3.0.
  - Expected result: Runnable service skeleton.
  - Verification: Build/tests/static checks pass. Java formatting, Checkstyle, compilation, unit/HTTP endpoint tests, build, OSV-Scanner, Gitleaks, and Docker build passed.
  - Learning: JVM service structure and typed domain modeling.
  - Subtasks:
    - [x] Build tool (Gradle/Maven) decision: Maven 3.10.3; Java 21 is selected in [ADR-0010](adr/0010-jvm-service-toolchain.md).
    - [x] Health/metrics/config.
    - [ ] Domain model for Booking/Inventory state machine.
    - [ ] PostgreSQL integration.
  - Repository: [`project-symphony-suite/booking-service`](https://github.com/project-symphony-suite/booking-service); commits `ba6dd8a`, `61c3ce5`, `cb243fc`, `4606ad1`.

### Milestone 3.4 — Payment Service (Java/Kotlin)

- [x] Task: Scaffold payment-service and payment simulator.
  - Why: Financial workflow with safe simulated provider.
  - Depends on: 3.0.
  - Expected result: Runnable service + simulator.
  - Verification: Tests pass; the deterministic simulator's provider contract and HTTP endpoint tests pass. Java formatting, Checkstyle, compilation, build, OSV-Scanner, Gitleaks, and Docker build passed; only the simulator is configured.
  - Learning: Idempotency and ledger-style records.
  - Subtasks:
    - [x] Define `PaymentProvider` port (domain-owned interface).
    - [x] Implement `SimulatedPaymentGatewayAdapter`.
    - [x] Wire adapter via config/DI composition root (no vendor SDK in domain).
    - [x] Add port contract tests reusable for future adapters.
    - [ ] Implement `SimulatedPaymentGatewayAdapter` configurable latency/failure behavior with payment-flow tests.
  - Repository: [`project-symphony-suite/payment-service`](https://github.com/project-symphony-suite/payment-service); commits `326f6fc`, `3ad3b91`, `454edc9`, `d9d6f9e`.

### Milestone 3.5 — Search Service (Python)

- [ ] Task: Scaffold search-service with strict typing and OpenSearch client.
  - Why: Discovery read model.
  - Depends on: 3.0.
  - Expected result: Runnable FastAPI/service skeleton.
  - Verification: ruff/pyright/mypy/tests pass. Operational scaffold checks pass (Ruff, mypy, unit/integration tests, pip-audit, Gitleaks, Docker build); OpenSearch connectivity and indexing remain incomplete, and pyright has not been added.
  - Learning: Typed Python service boundaries.
  - [ ] OpenSearch client, indexing APIs, and search/ranking behavior.
  - [x] Operational app, config validation, health/readiness/metrics, structured request logs, tests, container, and local quality gates.
  - Repository: [`project-symphony-suite/search-service`](https://github.com/project-symphony-suite/search-service); commit `e55d250`.

### Milestone 3.6 — Location Service (Rust)

- [x] Task: Scaffold location-service with strict clippy/rustfmt and operational endpoints.
  - Why: High-throughput real-time geo updates.
  - Depends on: 3.0.
  - Expected result: Runnable Rust service skeleton.
  - Verification: `make check` (format, clippy, type/compile, tests, build, cargo-audit, Gitleaks) and Docker build passed; health endpoints were exercised.
  - Learning: Rust service design, ownership, explicit errors.
  - [ ] Redis GEO updates and WebSocket location flow.
  - Repository: [`project-symphony-suite/location-service`](https://github.com/project-symphony-suite/location-service); commit `72e8642`.

### Milestone 3.7 — Matching Service (Go)

- [x] Task: Scaffold matching-service with strict tooling and operational endpoints.
  - Why: Concurrent ride matching.
  - Depends on: 3.0, Location API contract draft.
  - Expected result: Runnable Go service skeleton.
  - Verification: `make check`, Docker build, and operational endpoint checks passed.
  - Learning: Concurrency patterns and timeouts.
  - [ ] Matching algorithm, Location API client, and business-flow tests.
  - Repository: [`project-symphony-suite/matching-service`](https://github.com/project-symphony-suite/matching-service); commit `281728a`.

### Milestone 3.8 — Notification Service (TypeScript/Node.js)

- [x] Task: Scaffold notification-service and provider simulator adapters.
  - Why: Async fan-out delivery.
  - Depends on: 3.0.
  - Expected result: Runnable service + simulated email/SMS/push.
  - Verification: Tests; simulated delivery records. `npm run check`, adapter contract tests, HTTP integration test, npm audit, Gitleaks, and Docker build passed.
  - Learning: Async worker design.
  - Subtasks:
    - [x] Define provider-neutral ports (`EmailSender`, `SmsSender`, `PushSender`).
    - [x] Implement simulator adapters for each port.
    - [x] Ensure no provider SDK/types leak into domain/use cases.
    - [x] Add port contract tests for adapter swappability.
    - [ ] Queue/worker workflow and real provider configuration.
  - Repository: [`project-symphony-suite/notification-service`](https://github.com/project-symphony-suite/notification-service); commit `95ce451`.

### Milestone 3.9 — Analytics Service (Python)

- [ ] Task: Scaffold analytics-service and ingestion pipeline skeleton.
  - Why: Event-driven reporting.
  - Depends on: 3.0.
  - Expected result: Runnable service with ClickHouse connectivity.
  - Verification: Operational scaffold `make check` passed (Ruff, mypy, tests, 83.64% coverage, package build, pip-audit, Gitleaks); HTTP integration test and Docker build passed. ClickHouse/Kafka ingestion remains incomplete.
  - Learning: Analytical ingestion patterns remain pending until event and storage decisions are implemented.
  - [ ] Analytics ingestion pipeline with ClickHouse/Kafka connectivity.
  - [x] Operational app, config validation, health/readiness/metrics, structured request logs, tests, container, and local quality gates.
  - Repository: [`project-symphony-suite/analytics-service`](https://github.com/project-symphony-suite/analytics-service); commits `3b3ef17`, `4995c05`.

______________________________________________________________________

## Phase 4 — Database and Data Architecture

### Milestone 4.1 — Schema and Migration Standards

- [ ] Task: Define migration tool/conventions per language/service.
  - Why: Reproducible schema evolution.
  - Depends on: Phase 3 scaffolds.
  - Expected result: Migration commands/docs per service.
  - Verification: Fresh DB bootstrap works.
  - Learning: Schema lifecycle management.

### Milestone 4.2 — Transactional Data Models

- [ ] Task: Implement Identity/Booking/Payment schemas and migrations.
  - Why: Core source-of-truth data.
  - Depends on: 4.1.
  - Expected result: Normalized schemas, constraints, indexes.
  - Verification: migration tests; constraint tests.
  - Learning: ACID modeling, indexes, state machines.

### Milestone 4.3 — Caching and Ephemeral Data

- [ ] Task: Implement Redis usage patterns (cache-aside, idempotency, rate-limit, geo).
  - Why: Performance and correctness.
  - Depends on: 4.1.
  - Expected result: Documented key patterns and TTLs.
  - Verification: tests for hit/miss/invalidation/idempotency.
  - Learning: Cache trade-offs and failure modes.

### Milestone 4.4 — Search and Analytics Stores

- [ ] Task: Implement OpenSearch indexes and ClickHouse tables.
  - Why: Specialized read/analytics models.
  - Depends on: 4.1.
  - Expected result: Index/table mappings and ingestion.
  - Verification: query and ingestion tests.
  - Learning: Polyglot persistence.

### Milestone 4.5 — Backup/Restore Drill (Local)

- [ ] Task: Perform local backup/restore drill for PostgreSQL and OpenSearch.
  - Why: Backups must be tested.
  - Depends on: 4.2, 4.4.
  - Expected result: Documented restore procedure and evidence.
  - Verification: restored data matches expected state.
  - Learning: Recovery mechanics.

______________________________________________________________________

## Phase 5 — Messaging and Event-Driven Architecture

### Milestone 5.1 — Kafka Foundations

- [ ] Task: Define topic naming, partitions, retention, and event envelope.
  - Why: Consistent event backbone.
  - Depends on: Phase 4.
  - Expected result: Topic/catalog spec in contracts/events.
  - Verification: schema lint/checklist.
  - Learning: Event log design.

### Milestone 5.2 — Transactional Outbox

- [ ] Task: Implement outbox in Booking and Payment.
  - Why: Reliable event publication.
  - Depends on: 5.1.
  - Expected result: DB change + event publication are consistent.
  - Verification: failure injection shows no lost/phantom events.
  - Learning: Outbox pattern.

### Milestone 5.3 — Consumers and Idempotency

- [ ] Task: Implement Search/Notification/Analytics consumers.
  - Why: Async fan-out and read models.
  - Depends on: 5.2.
  - Expected result: Events consumed idempotently.
  - Verification: duplicate-event test causes no double side effects.
  - Learning: At-least-once delivery handling.

### Milestone 5.4 — Retries, DLQ, and Queue Workflows

- [ ] Task: Implement retry/backoff/DLQ for consumers and notification dispatch queue.
  - Why: Handle transient/permanent failures safely.
  - Depends on: 5.3.
  - Expected result: Poison messages land in DLQ; transient failures retry.
  - Verification: fault injection tests.
  - Learning: Operational messaging patterns.

______________________________________________________________________

## Phase 6 — Distributed Transactions and Consistency

### Milestone 6.1 — Booking-Payment Saga

- [ ] Task: Implement booking creation + payment authorization saga.
  - Why: Core distributed workflow.
  - Depends on: Phases 4-5.
  - Expected result: Confirm/cancel/expire flows work across services.
  - Verification: integration tests for success/failure/timeout.
  - Learning: Sagas and compensating actions.

### Milestone 6.2 — Idempotency and Concurrency

- [ ] Task: Implement idempotency keys and concurrency controls.
  - Why: Prevent duplicate bookings/payments.
  - Depends on: 6.1.
  - Expected result: Safe retries and conflict handling.
  - Verification: concurrent request tests; duplicate submission tests.
  - Learning: Distributed correctness.

### Milestone 6.3 — Consistency Demonstrations

- [ ] Task: Document and demonstrate CAP/PACELC/2PC-vs-saga trade-offs.
  - Why: Understand theory behind implementation.
  - Depends on: 6.1.
  - Expected result: Written analysis + practical demo.
  - Verification: learning review.
  - Learning: Consistency models.

______________________________________________________________________

## Phase 7 — Security Architecture

### Milestone 7.1 — Authentication & Authorization

- [ ] Task: Implement JWT auth, RBAC, and resource-level ABAC checks.
  - Why: Secure access control.
  - Depends on: Phase 3 identity/gateway.
  - Expected result: Protected endpoints with role/ownership checks.
  - Verification: auth tests (positive/negative).
  - Learning: AuthN/AuthZ in distributed systems.

### Milestone 7.2 — Secrets and Transport Security

- [ ] Task: Implement secrets management and TLS strategy (local + cloud plan).
  - Why: Protect credentials/data in transit.
  - Depends on: 7.1.
  - Expected result: No secrets in git; TLS plan/config.
  - Verification: secret scan; config review.
  - Learning: Key/secret lifecycle.

### Milestone 7.3 — App/Container Security Controls

- [ ] Task: Add input validation hardening, audit logs, rate limits, container hardening.
  - Why: Reduce common attack surface.
  - Depends on: 7.1.
  - Expected result: Security checklist passing.
  - Verification: security tests and scans.
  - Learning: Practical secure-by-default engineering.

### Milestone 7.4 — Threat Model

- [ ] Task: Create threat models for auth, booking, payment, and ride flows.
  - Why: Identify abuse/failure paths.
  - Depends on: 7.1-7.3.
  - Expected result: Threat model docs with mitigations.
  - Verification: review against OWASP API risks.
  - Learning: Threat modeling.

______________________________________________________________________

## Phase 8 — Real-Time Systems

### Milestone 8.1 — WebSocket/SSE Infrastructure

- [ ] Task: Implement authenticated WS connections, heartbeats, reconnect.
  - Why: Real-time updates.
  - Depends on: Phases 3,7.
  - Expected result: Stable real-time channel.
  - Verification: connect/disconnect/reconnect tests.
  - Learning: Stateful real-time connections.

### Milestone 8.2 — Location Ingestion and Nearby Query

- [ ] Task: Implement driver location updates and geo proximity queries.
  - Why: Ride matching depends on fresh location.
  - Depends on: 8.1, location/matching services.
  - Expected result: Nearby driver lookup works.
  - Verification: geo tests; latency checks.
  - Learning: Geo indexing and freshness.

### Milestone 8.3 — Ride Status Fan-out

- [ ] Task: Implement ride status/location fan-out with backpressure.
  - Why: Keep riders/drivers updated safely.
  - Depends on: 8.2.
  - Expected result: Real-time updates without overload.
  - Verification: load/fan-out tests.
  - Learning: Fan-out and backpressure.

______________________________________________________________________

## Phase 9 — Reliability and Resilience

### Milestone 9.1 — Resilience Patterns

- [ ] Task: Implement timeouts, retries, circuit breakers, bulkheads, graceful shutdown.
  - Why: Prevent cascading failures.
  - Depends on: Phases 3-8.
  - Expected result: Services degrade safely.
  - Verification: failure injection tests.
  - Learning: Reliability patterns.

### Milestone 9.2 — Failure Experiments

- [ ] Task: Execute required failure experiments and document outcomes.
  - Why: Validate behavior under failure.
  - Depends on: 9.1.
  - Expected result: Experiment reports with evidence.
  - Verification: logs/metrics/traces captured per experiment.
  - Learning: Incident diagnosis and recovery.

______________________________________________________________________

## Phase 10 — Observability

### Milestone 10.1 — Instrumentation

- [ ] Task: Instrument all services with OpenTelemetry logs/metrics/traces.
  - Why: End-to-end visibility.
  - Depends on: Phase 2 observability stack.
  - Expected result: Unified telemetry.
  - Verification: trace crosses services.
  - Learning: Distributed tracing.

### Milestone 10.2 — Dashboards and Alerts

- [ ] Task: Build Grafana dashboards and Prometheus alerts.
  - Why: Operational awareness.
  - Depends on: 10.1.
  - Expected result: RED/USE/business dashboards and alerts.
  - Verification: alert firing tests.
  - Learning: SLI/SLO-driven ops.

______________________________________________________________________

## Phase 11 — Docker and Kubernetes

### Milestone 11.1 — Container Hardening

- [ ] Task: Harden Dockerfiles (multi-stage, non-root, minimal images).
  - Why: Secure, efficient images.
  - Depends on: Phase 3.
  - Expected result: Production-quality images.
  - Verification: image scan, size review, runtime tests.
  - Learning: Container best practices.

### Milestone 11.2 — Local Kubernetes

- [ ] Task: Deploy stack to kind/minikube with manifests/Helm.
  - Why: Learn orchestration.
  - Depends on: 11.1.
  - Expected result: Services run on K8s.
  - Verification: pods healthy, ingress works, rollout/rollback works.
  - Learning: K8s primitives.

### Milestone 11.3 — K8s Operations

- [ ] Task: Configure probes, HPA, resource limits, ConfigMaps/Secrets, PVs.
  - Why: Operational readiness.
  - Depends on: 11.2.
  - Expected result: Resilient K8s deployment.
  - Verification: scale and self-healing tests.
  - Learning: K8s runtime management.

______________________________________________________________________

## Phase 12 — CI/CD and Platform Engineering

### Milestone 12.1 — CI Pipelines

- [ ] Task: Implement GitHub Actions for lint/type/test/build/scan.
  - Why: Enforce standards automatically.
  - Depends on: Phase 3 standards.
  - Expected result: PR/push quality gates.
  - Verification: failing checks block merges.
  - Learning: CI as governance.

### Milestone 12.2 — Artifact and Delivery

- [ ] Task: Build/push images to registry with versioning/SBOM metadata.
  - Why: Traceable deployments.
  - Depends on: 12.1.
  - Expected result: Versioned images.
  - Verification: pull/run image by digest.
  - Learning: Artifact management.

### Milestone 12.3 — GitOps

- [ ] Task: Implement Argo CD (evaluate Devtron) for K8s deployments.
  - Why: Declarative continuous delivery.
  - Depends on: 11.2, 12.2.
  - Expected result: Git-driven deployment/reconciliation.
  - Verification: config change syncs; rollback via git revert.
  - Learning: GitOps model.

______________________________________________________________________

## Phase 13 — Terraform and AWS Infrastructure

### Milestone 13.1 — Terraform Foundation

- [ ] Task: Create Terraform modules and remote-state plan.
  - Why: Reproducible cloud infra.
  - Depends on: Phase 1 infra design.
  - Expected result: Reviewed Terraform plan (no apply without approval).
  - Verification: `terraform fmt/validate/plan`.
  - Learning: IaC workflow.

### Milestone 13.2 — AWS Network & Core Services

- [ ] Task: Provision VPC, subnets, routing, SGs, IAM, ECR, S3, KMS, Secrets Manager (approved only).
  - Why: Secure cloud foundation.
  - Depends on: 13.1 + explicit approval.
  - Expected result: Minimal secure AWS base.
  - Verification: Terraform outputs; connectivity tests; cost check.
  - Learning: AWS networking/IAM.

### Milestone 13.3 — AWS Compute/Data

- [ ] Task: Provision EKS and data services (approved choices).
  - Why: Run production-like stack.
  - Depends on: 13.2.
  - Expected result: Cluster and data stores ready.
  - Verification: kubectl access, DB connectivity, smoke tests.
  - Learning: Managed vs self-managed trade-offs.

______________________________________________________________________

## Phase 14 — Production Deployment

### Milestone 14.1 — Cloud Deployment

- [ ] Task: Deploy services to AWS/K8s with TLS, DNS, secrets, observability.
  - Why: Real production-like operation.
  - Depends on: Phases 11-13.
  - Expected result: Healthy deployment.
  - Verification: smoke tests, dashboards, alerts.
  - Learning: End-to-end deployment.

### Milestone 14.2 — Release Strategies

- [ ] Task: Demonstrate rolling, blue-green, canary, and rollback.
  - Why: Safe releases.
  - Depends on: 14.1.
  - Expected result: Documented release demos.
  - Verification: controlled rollout/rollback evidence.
  - Learning: Deployment risk management.

______________________________________________________________________

## Phase 15 — Performance and Capacity Engineering

### Milestone 15.1 — Load/Stress/Soak Testing

- [ ] Task: Create and run load tests for booking, search, ride matching.
  - Why: Understand limits.
  - Depends on: Phase 14 or stable local/staging env.
  - Expected result: Baseline latency/throughput report.
  - Verification: p50/p95/p99 and error rates captured.
  - Learning: Capacity planning.

### Milestone 15.2 — Profiling and Optimization

- [ ] Task: Profile bottlenecks and apply justified optimizations.
  - Why: Improve based on evidence.
  - Depends on: 15.1.
  - Expected result: Measured improvements with no premature complexity.
  - Verification: before/after metrics.
  - Learning: Evidence-based performance work.

______________________________________________________________________

## Phase 16 — Chaos Engineering and Disaster Recovery

### Milestone 16.1 — Chaos Experiments

- [ ] Task: Run controlled chaos experiments (network, pod kill, AZ simulation, broker/db failures).
  - Why: Validate resilience.
  - Depends on: Phases 9,10,14.
  - Expected result: Experiment reports and fixes.
  - Verification: steady-state/SLO impact measured.
  - Learning: Chaos engineering discipline.

### Milestone 16.2 — DR Drills

- [ ] Task: Execute backup/restore and failover drills; measure RTO/RPO.
  - Why: Prove recoverability.
  - Depends on: 16.1.
  - Expected result: DR evidence and gaps.
  - Verification: restore success; RTO/RPO recorded.
  - Learning: Real recovery operations.

______________________________________________________________________

## Phase 17 — Cost Optimization and Architecture Review

### Milestone 17.1 — Cost Review

- [ ] Task: Measure actual local/cloud costs and optimize.
  - Why: Cost-aware engineering.
  - Depends on: Phase 13-16.
  - Expected result: Cost report and rightsizing actions.
  - Verification: budget/cost data compared to estimate.
  - Learning: Cost-performance trade-offs.

### Milestone 17.2 — Final Architecture Review

- [ ] Task: Conduct final review against acceptance criteria.
  - Why: Confirm system and learning goals met.
  - Depends on: all prior phases.
  - Expected result: Final report mapping evidence to acceptance criteria.
  - Verification: walkthrough/demo and checklist signoff.
  - Learning: End-to-end systems reasoning.
