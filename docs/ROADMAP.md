# Roadmap

This roadmap sequences the project from architecture to production-like operation. Each phase ends with a review/approval gate. No phase is skipped silently.

## Execution Workflow (applies to every milestone)

Architecture → Explanation → Approval → Implementation → Testing → Verification → Documentation → TODO Update → Learning Review → Next Approval.

## Phase 1 — Architecture and System Design (Completed; approved 2026-12-20)

**Goal:** Establish the authoritative architecture, boundaries, contracts strategy, risks, and learning plan.

- Deliverables: master constitution, architecture docs, ADRs, diagrams, TODO, service catalog, cost/risk assessment.
- Exit criteria: you review and explicitly approve the architecture package.

## Phase 2 — Local Infrastructure and Development Environment

**Goal:** Reproducible local lab with core dependencies and local quality enforcement.

- Introduce: Docker, Docker Compose, local networking, env/secrets handling, Makefile/task runner, local observability stack baseline.
- Quality foundation (before first service): per-language format/lint/static/type/test/build commands, repo-level checks, Git hooks, dependency/secret scanning where practical, pinned toolchains, and `docs/QUALITY_STANDARDS.md`.
- Dependencies: PostgreSQL, Redis, Kafka (+ UI), RabbitMQ (if selected), OpenSearch, ClickHouse, MinIO, OpenTelemetry Collector, Prometheus, Grafana, Loki, Tempo/Jaeger.
- Exit criteria: all core dependencies run locally; health checks and basic connectivity verified; local quality gates run with non-zero failures on violations; resource usage documented.

## Phase 3 — Polyglot Service Implementation (Foundations)

**Goal:** Build minimal vertical slices per service with strict standards.

- Order: Identity -> API Gateway -> Booking -> Payment -> Search -> Location -> Matching -> Notification -> Analytics.
- Each service: scaffold, strict tooling, health endpoints, config, tests, Dockerfile, README, basic API.
- External integrations (payment/messaging/maps/storage etc.) must use port/adapter boundaries: domain owns port interface; simulator/vendor adapters wired by config/DI; no vendor SDK in domain logic.
- Exit criteria: each service runs locally, passes quality gates, exposes health/metrics, has documented API, and any external integration is swappable via adapter + config.

**Service-slice checkpoint (2026-12-21):** All nine service repositories now have tested Phase 3 APIs and domain behavior: Identity register/login/profile, Gateway identity routing/auth, Booking lifecycle, Payment simulator-backed intents, Search indexing/query, Location update/nearby, Matching nearest-driver selection through Location, Notification simulator delivery, and Analytics event ingestion/reporting. Each service's operational endpoints and quality checks remain in place. The reusable port/adapter conventions are documented in `docs/ADAPTER_PATTERNS.md`.

At the Phase 3 checkpoint, data-platform adapters were sequenced under Phase 4 (PostgreSQL, Redis, OpenSearch, ClickHouse), queue/Kafka integrations under Phase 5, and WebSocket streaming under Phase 8. These are later-phase deliverables, not silently implemented ahead of their architecture gates. The updated service Docker images could not be rebuilt in this environment because Docker Desktop has no executable; their prior scaffold images were built at the scaffolding checkpoint.

## Phase 4 — Database and Data Architecture

**Goal:** Implement real data ownership and persistence patterns.

- Migrations, schemas, indexes, constraints, connection pooling, transactions, idempotency keys.
- Redis caching/idempotency/geo patterns; OpenSearch indexing; ClickHouse ingestion tables.
- Exit criteria: per-service DB ownership enforced; migrations reproducible; backup/restore drill locally.

**Completed:** Service persistence adapters, migration bootstraps, Redis failure and expiry checks, OpenSearch and ClickHouse integration checks, and local recovery drills passed. See [TODO.md](TODO.md) and [LOCAL_DEVELOPMENT.md](LOCAL_DEVELOPMENT.md) for evidence. Phase 5 was approved with protected pull requests for each repository.

## Phase 5 — Messaging and Event-Driven Architecture

**Goal:** Reliable async communication.

- Kafka topics, producers/consumers, schemas, outbox, retries, DLQ, consumer groups.
- Notification queue workflow (RabbitMQ/Redis Streams as decided).
- Exit criteria: domain events flow end-to-end; duplicate/retry scenarios demonstrated.

The [event catalog](../contracts/events/README.md) defines two event streams and three independent consumer groups. [Local verification](LOCAL_DEVELOPMENT.md#phase-5-messaging-verification) traces four events through Kafka, OpenSearch, ClickHouse and RabbitMQ.

## Phase 6 — Distributed Transactions and Consistency

**Goal:** Handle cross-service workflows correctly.

- Booking-payment saga, compensation, idempotency, state machines, consistency trade-offs.
- Demonstrate 2PC conceptually; implement saga/outbox practically.
- Exit criteria: booking/payment consistency verified under success/failure/duplicate/timeout cases.

The [Phase 6 drill](SAGA.md) covers offline recovery, duplicate submissions, declines, expiry and authorization reversal. The saga and quality hardening PRs have merged. See [the progress record](TODO.md) for coverage evidence.

## Phase 6.1 — Engineering Quality Hardening

Completed. Extended the required PR check with language-specific analysis, coverage thresholds and failure-path tests. See [runtime safety](RUNTIME_SAFETY.md) for the verification procedure and remaining risks.

## Phase 7 — Security Architecture

**Status:** Awaiting explicit approval. Start with milestone 7.1 in [TODO](TODO.md).

**Goal:** Secure-by-default system.

- JWT/OAuth2/OIDC model, RBAC/ABAC, secrets management, TLS, input validation, audit logs, rate limiting, dependency/container scanning.
- Exit criteria: auth/authz flows work; security tests pass; threat model documented.

## Phase 8 — Real-Time Systems

**Goal:** Real-time ride/location/notification flows.

- WebSockets/SSE, heartbeats, reconnect, geo updates, fan-out/backpressure.
- Exit criteria: live location and ride status updates demonstrated with failure handling.

## Phase 9 — Reliability and Resilience

**Goal:** Make failures controlled and recoverable.

- Timeouts, retries, circuit breakers, bulkheads, graceful shutdown, degradation.
- Failure experiments and runbooks.
- Exit criteria: required failure scenarios executed and documented.

## Phase 10 — Observability

**Goal:** Make the system explainable in operation.

- OpenTelemetry instrumentation, Prometheus metrics, Grafana dashboards, Tempo/Jaeger traces, Loki logs, alerts, SLOs.
- Exit criteria: a request can be traced end-to-end; dashboards/alerts exist.

## Phase 11 — Docker and Kubernetes

**Goal:** Production-like orchestration.

- Harden Dockerfiles, Compose full stack, then local Kubernetes (kind/minikube).
- K8s manifests/Helm, config/secrets, probes, HPA, resource limits, network policies.
- Exit criteria: system runs on local K8s; rolling update and rollback demonstrated.

## Phase 12 — CI/CD and Platform Engineering

**Goal:** Automated quality and delivery.

- GitHub Actions pipelines, build/test/scan/publish, artifact/versioning, GitOps (Argo CD/Devtron evaluation).
- Exit criteria: CI enforces standards; CD deploys to local/staging target via GitOps.

## Phase 13 — Terraform and AWS Infrastructure

**Goal:** Learn cloud infrastructure hands-on.

- Terraform modules/state, VPC, IAM, EKS/ECS decision execution, RDS, ElastiCache, S3, ECR, ALB, Route53, CloudFront, WAF, KMS, Secrets Manager.
- Exit criteria: approved minimal AWS environment provisioned and documented; cleanup verified.

## Phase 14 — Production Deployment

**Goal:** Deploy and operate the system in cloud.

- Environment promotion, secrets, TLS, DNS, scaling, rollout strategies.
- Exit criteria: production-like deployment healthy with observability and rollback.

## Phase 15 — Performance and Capacity Engineering

**Goal:** Understand limits and bottlenecks.

- Load/stress/soak tests, profiling, query tuning, pool tuning, capacity plan.
- Exit criteria: baseline SLOs and capacity numbers documented.

## Phase 16 — Chaos Engineering and Disaster Recovery

**Goal:** Validate resilience and recovery.

- Fault injection, AZ failure simulation, backup/restore, RTO/RPO drills.
- Exit criteria: DR runbooks tested; recovery evidence captured.

## Phase 17 — Cost Optimization and Architecture Review

**Goal:** Evaluate system quality and cost.

- Cost allocation, rightsizing, architecture retrospective, trade-off review.
- Exit criteria: final review shows system meets acceptance criteria and learning objectives.

## Milestone Approval Gate (mandatory)

At the end of every phase/milestone:

1. Present what was built.
1. Explain how it works.
1. Demonstrate tests/operation.
1. Demonstrate failure handling (where applicable).
1. Show docs/TODO updates.
1. Ask for explicit approval to proceed.
