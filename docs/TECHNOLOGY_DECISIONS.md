# Technology Decisions (Initial Matrix)

This document records the initial technology choices for Phase 1. Final/changed decisions require ADRs in `docs/adr/`.

## 1. Service Language Selection (Mandatory Mapping)

| Service | Language | Workload | Why this language | Trade-offs | Alternatives considered |
|---|---|---|---|---|---|
| API Gateway | TypeScript / Node.js | I/O-heavy routing, proxying, WS | Excellent async I/O, fast iteration, strong ecosystem for HTTP/WS | Single-threaded CPU limits; requires strict typing discipline | Go (fast/simple), Java (heavier) |
| Identity Service | Go | Auth, CRUD, moderate concurrency | Simple deployment, good concurrency, strong stdlib HTTP/crypto ecosystem | Verbose error handling; weaker generics ergonomics for some patterns | Java (heavy), Rust (slower dev) |
| Booking Service | Java / Kotlin | Transactional domain workflow | Mature JVM ecosystem, strong typing, transactions/ORM/messaging support | Higher memory/runtime footprint | Go (simpler but less rich domain tooling), C# |
| Payment Service | Java / Kotlin | Financial workflow, ledger-like records | Strong correctness tooling, mature ecosystem, transaction support | Verbose/heavier runtime | Go, Rust |
| Search Service | Python | Search/indexing/ranking integration | Fast development, rich data/text ecosystem | Lower runtime throughput; packaging discipline needed | Java, Go |
| Matching Service | Go | Latency-sensitive concurrent matching | Goroutines/channels, low-latency services, simple ops | GC pauses (usually small) | Rust (more control), Java |
| Location Service | Rust | High-throughput location ingest, memory safety | Performance, memory safety, predictable latency | Steeper learning curve, slower iteration | Go, C++ |
| Notification Service | TypeScript / Node.js | Async I/O, provider integrations | Good for queue consumers/webhooks/I/O fan-out | CPU-bound work unsuitable | Go, Python |
| Analytics Service | Python | ETL/aggregation/reporting | Data ecosystem, rapid iteration | Not ideal for low-latency API hot paths | Java/Scala, SQL-only |

## 2. Core Platform Technologies

| Category | Choice | Why | Alternatives | Notes |
|---|---|---|---|---|
| API style (external) | REST + OpenAPI | Universal client compatibility, clear docs | GraphQL, gRPC-web | GraphQL may be evaluated for gateway composition later |
| API style (internal) | REST + selective gRPC | REST simplicity; gRPC for low-latency/internal typed contracts | All REST, all gRPC | Use gRPC where latency/streaming/schema value is clear (Location/Matching) |
| Event broker | Apache Kafka | Durable event log, replay, consumer groups, ecosystem | NATS JetStream, Pulsar | Kafka is primary backbone for domain events |
| Work queue | RabbitMQ (or Redis Streams for simple cases) | Retry/DLQ/task queue semantics for notifications | SQS, Kafka-only | Use where job queue semantics fit better than log replay |
| Relational DB | PostgreSQL | ACID, maturity, JSONB, indexing, extensions | MySQL | Default source-of-truth DB |
| Cache / ephemeral geo | Redis | Low latency, TTL, GEO, locks/counters | Memcached, KeyDB | Shared infra, separate logical keyspaces |
| Search index | OpenSearch | Full-text/geo search, aggregations | Elasticsearch, Meilisearch | Read model only |
| Analytics store | ClickHouse | Fast columnar aggregates over events | BigQuery, Druid | Local via Docker; cloud alternative evaluated later |
| Object storage | S3-compatible (MinIO local, S3 AWS) | Cheap durable object storage | GCS, local FS | Archives, exports, backups |
| Contracts | OpenAPI + Protobuf + JSON Schema/Avro (ADR) | Explicit contracts across polyglot services | Ad hoc JSON | Event schema format finalized in ADR-0006 |
| Containers | Docker | Standard packaging | Podman | Multi-stage builds required |
| Local orchestration | Docker Compose -> kind/minikube | Progressive complexity | k3d, Rancher Desktop | Compose first for speed |
| Orchestration | Kubernetes | Industry-standard scheduling/scaling/service discovery | ECS, Nomad | EKS target on AWS |
| IaC | Terraform | Declarative infra, AWS ecosystem | Pulumi, CDK | Remote state later |
| CI/CD | GitHub Actions | Repo-native automation | GitLab CI, Jenkins | OIDC to AWS later |
| GitOps | Argo CD (evaluate Devtron later) | Declarative K8s reconciliation | Flux, Devtron | Devtron evaluated as platform UI |
| Observability | OpenTelemetry + Prometheus + Grafana + Tempo/Jaeger + Loki | Vendor-neutral instrumentation, standard stack | Datadog, New Relic | Cost-aware local-first |
| Secrets | .env/local secret files (dev) -> AWS Secrets Manager/KMS | Safe progression | Vault | No secrets in git |

## 3. Cross-Cutting Standards

| Area | Standard | Enforcement |
|---|---|---|
| TypeScript | `strict`, no `any`, runtime validation (zod/valibot) | tsconfig, eslint, prettier, CI |
| Python | type hints + Pyright/mypy strict; pydantic at boundaries | ruff, pyright/mypy, pytest, CI |
| Go | explicit errors, context propagation, interfaces at consumer | gofmt, go vet, golangci-lint, CI |
| Java/Kotlin | strong domain types, null-safety, immutability where practical | compiler checks, SpotBugs/Detekt/Checkstyle, JUnit, CI |
| Rust | no unsafe/unwrap in prod paths, clippy clean | rustfmt, clippy, cargo test, CI |
| API versioning | `/v1` prefix, backward-compatible changes | OpenAPI lint/review |
| Event versioning | versioned schemas, backward-compatible evolution | schema registry/lint rules (lightweight initially) |
| Auth | OAuth2/OIDC-style JWT access tokens | gateway + identity |
| IDs | UUID/ULID (ADR) | per-service schemas |
| Time | UTC everywhere, RFC3339 | API/schema conventions |

## 4. External Integration Pattern (Mandatory)

| Decision | Choice | Why | Alternatives | Notes |
|---|---|---|---|---|
| External integration style | Port/Adapter (Hexagonal) | Prevent vendor lock-in; keep domain testable | Direct SDK calls in use cases | No vendor SDK in domain/application layer |
| Adapter selection | Config + DI composition root | Swap simulator/provider without code rewrite | compile-time forks | default simulator adapters in lab |
| Provider contracts | Provider-neutral domain ports | Stable internal model | provider-shaped domain | map provider payloads in adapters |
| Integration testing | Port contract tests + adapter tests | Ensure swappability | ad-hoc tests | every adapter passes same contract tests |

JVM scaffold toolchain selection is recorded in [ADR-0010](adr/0010-jvm-service-toolchain.md): Java 21 and Maven 3.10.3 for Booking and Payment.

## 4. Rejected / Deferred (Initial)

| Technology | Status | Reason |
|---|---|---|
| Single language for all services | Rejected | Violates learning objective and workload-fit principle |
| Service mesh (Istio/Linkerd) day 1 | Deferred | Adds complexity before baseline K8s/observability is understood |
| Multi-region active-active in early phases | Deferred | High complexity/cost; design documented, implement later |
| Real payment provider | Rejected | Safety/compliance; simulator adapter only (via PaymentProvider port) |
| Kubernetes before Docker Compose baseline | Deferred | Bad learning order; start simple and observable |
| Shared database across services | Rejected | Breaks ownership and independent evolution |
| GraphQL as primary external API | Deferred | REST is simpler baseline; may add at gateway later |

## 5. Decision Governance

- Initial mapping above is locked.
- Any change requires an ADR with problem, alternatives, trade-offs, cost/ops impact, and rollback/migration plan.
- "Convenience" is not sufficient justification for a technology change.
