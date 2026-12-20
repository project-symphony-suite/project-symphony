# Architecture

## 1. Purpose

Project Symphony is a distributed platform combining **accommodation booking** and **ride-hailing**. The architecture is designed as a learning laboratory: it intentionally includes the major concerns of production backend systems (polyglot services, multiple datastores, sync/async communication, distributed transactions, security, observability, Kubernetes, CI/CD, cloud infrastructure) while keeping scope controlled through simulated external integrations.

This document describes the **target architecture**. Phase 1 produces design only; implementation follows only after explicit approval.

## 2. Architectural Style

- **Polyglot microservices** with independent build/deploy boundaries. Hybrid repo model (ADR-0009): platform repo for governance/contracts/infra/testing; one repo per service for independent delivery.
- **Domain-Driven Design** with explicit bounded contexts and service ownership.
- **Database-per-service** (logical ownership; physical instances may be shared in local dev for resource reasons, but ownership/credentials/schema boundaries remain separate).
- **Hybrid communication:** synchronous (REST/gRPC) for request/response where immediate answers are needed; asynchronous (Kafka/RabbitMQ/events) for decoupling, workflows, and integration.
- **Event-driven integration** with transactional outbox for reliable state-change publication.
- **API Gateway** as the single external entry point for clients.
- **Defense in depth** across edge, network, service, and data layers.
- **Observability by default** (structured logs, metrics, traces, correlation IDs).

## 3. System Context

Actors:

- **Guest/Rider (mobile/web client):** browses listings, books stays, requests rides, pays, receives notifications.
- **Host:** manages property listings and availability.
- **Driver:** manages profile/vehicle, shares location, accepts rides.
- **Admin/Operator:** reviews reports, fraud signals, operational metrics.
- **External providers (simulated):** payment gateway, maps/geocoding, SMS/email/push providers. All external integrations are accessed through port/adapter (hexagonal) interfaces; vendor SDKs never enter domain logic.

High-level flow:

1. Client requests enter through CDN/WAF/LB/Reverse Proxy/API Gateway.
1. Gateway authenticates/validates/routes to domain services.
1. Services own their data and publish domain events.
1. Async consumers handle notifications, analytics, search indexing, and workflow steps.
1. Real-time location/ride updates flow over WebSockets/SSE via gateway/notification channels.

See `docs/diagrams/system-context.mmd` and `docs/diagrams/container-architecture.mmd`.

## 4. Bounded Contexts and Service Boundaries

| Bounded Context | Service | Owns | Key Responsibilities |
|---|---|---|---|
| Edge Access | API Gateway (TS/Node) | No domain data | Auth token verification, routing, rate limiting, request shaping, API composition for simple cases, WS termination/proxy |
| Identity & Access | Identity Service (Go) | Users, credentials metadata, roles, sessions/tokens metadata | Registration, login, token issuance/refresh, profile, RBAC/ABAC policy data |
| Property & Inventory | Listing/Inventory (part of Booking domain initially split by phase) | Properties, listings, availability, inventory locks | Listing CRUD, availability calendar, inventory reservation/release |
| Booking | Booking Service (Java/Kotlin) | Bookings, reservations, booking state machine | Booking lifecycle, idempotent booking creation, saga participation |
| Pricing | Pricing component (module in Booking initially; extractable later) | Pricing rules/quotes | Fare/rate calculation, quotes, surge/seasonal rules (simulated) |
| Payments | Payment Service (Java/Kotlin) | Payment intents, transactions, ledger entries, refunds | Payment orchestration, idempotency, capture/refund, reconciliation records |
| Discovery | Search Service (Python) | Search index/read model | Listing/driver/search indexing, geo/text search, ranking |
| Ride Matching | Matching Service (Go) | Match attempts, offers, matching state | Candidate driver selection, offer/accept workflow, timeout handling |
| Real-Time Location | Location Service (Rust) | Recent driver locations, geo state | Location ingestion, geo indexing, proximity queries, presence/heartbeat handling |
| Messaging | Notification Service (TS/Node) | Notification records/templates metadata | Email/SMS/push simulation, in-app notifications, delivery tracking |
| Trust & Safety | Fraud/Risk (initially module + rules; later service) | Risk signals/cases | Risk scoring, rule evaluation, alerts (simulated) |
| Analytics & Reporting | Analytics Service (Python) | Analytical read models/warehouse tables | Event ingestion, aggregates, reports, operational metrics |
| Driver/Ride Operations | Ride lifecycle (split across Matching/Location/Booking-like ride service as it evolves) | Rides, driver state | Driver onboarding/state, ride request/accept/start/complete/cancel |

### Boundary principles

- A service owns its data and business rules. Other services access it via API or events, not direct DB access.
- Shared concepts (User, Booking, Payment, Ride) have a single source of truth; others keep local read models.
- "Booking" in this platform covers **stay reservations**; "Ride" covers ride-hailing trips. They share identity/payment/notification infrastructure but have distinct lifecycles.
- The initial 9 deployable services are mandatory. Some contexts (pricing, fraud, driver/ride ops) start as modules within the nearest owning service and may be extracted when justified by an ADR.

## 5. Service Communication Patterns (Summary)

| Source | Target | Style | Purpose |
|---|---|---|---|
| Client | API Gateway | HTTPS REST / WebSocket | External entry |
| Gateway | Identity | REST/gRPC | Token introspection/user lookup (prefer local JWT validation; remote calls for admin/session checks) |
| Gateway | Booking/Payment/Search/Matching/Location | REST | Public API routing |
| Booking | Payment | Async event + REST command (controlled) | Payment initiation/status; saga coordination |
| Payment | Booking | Async event | Payment authorized/failed/refunded |
| Booking/Payment/Ride/Identity | Kafka | Async events | Domain events for indexing, notifications, analytics |
| Kafka | Search | Async consumer | Index updates |
| Kafka | Notification | Async consumer | Notification triggers |
| Kafka | Analytics | Async consumer | ETL/aggregation |
| Matching | Location | gRPC/REST | Nearby driver query |
| Matching | Notification | Event-driven via Kafka | Driver offer notifications |
| Location | Gateway/Clients | WebSocket/SSE | Real-time location/ride status updates |
| Services | OpenTelemetry Collector | OTLP | Traces/metrics/log export |

See `docs/COMMUNICATION.md` for details.

## 6. Data Ownership (Summary)

| Service | Primary Store | Secondary | Notes |
|---|---|---|---|
| Identity | PostgreSQL | Redis (sessions/rate-limit/token blacklist) | Strong consistency for credentials/roles |
| Booking | PostgreSQL | Redis (idempotency/locks/cache) | Transactional booking state machine |
| Payment | PostgreSQL | Redis (idempotency) | Ledger-like records, immutable transaction history |
| Search | OpenSearch | Redis (query cache) | Read model/index; rebuilt from events |
| Matching | Redis + PostgreSQL (minimal) | Kafka | Low-latency ephemeral state in Redis; durable audit in Postgres |
| Location | Redis (geo) + ephemeral in-memory | Kafka (optional events) | Hot geo state; short retention |
| Notification | PostgreSQL | RabbitMQ/Redis Streams | Delivery records/templates; async dispatch queue |
| Analytics | ClickHouse | S3 (raw/archive) | Aggregates and event warehouse |
| Gateway | None (stateless) | Redis (rate limit/cache) | No domain ownership |

See `docs/DATA_ARCHITECTURE.md`.

## 7. Key Architectural Flows

### 7.1 Stay Booking (happy path)

1. Client searches listings (Gateway -> Search).
1. Client requests booking quote (Gateway -> Booking/Pricing).
1. Booking creates booking in `PENDING_PAYMENT` with idempotency key and outbox event.
1. Payment intent created; client completes simulated payment through a PaymentProvider port (simulator adapter in lab).
1. Payment service records transaction, emits `PaymentAuthorized`.
1. Booking consumes event, confirms reservation, emits `BookingConfirmed`.
1. Notification sends confirmation; Search/Analytics consume events.

### 7.2 Ride Request (happy path)

1. Rider requests ride (Gateway -> Matching/Ride API).
1. Matching queries Location for nearby drivers.
1. Matching selects candidates, sends offers (event/notification).
1. Driver accepts; ride becomes `ASSIGNED`.
1. Location streams driver position; rider sees updates via WebSocket.
1. Ride completes; Payment captures fare; events feed analytics/notifications.

### 7.3 Failure-aware principle

Every cross-service workflow uses timeouts, retries with backoff (where safe), idempotency keys, correlation IDs, and explicit state transitions. No distributed workflow assumes exactly-once delivery.

## 8. Deployment Topology (Target)

- **Local dev:** Docker Compose for dependencies + selected services; local Kubernetes (kind/minikube) later.
- **Cloud target:** AWS (EKS, RDS, ElastiCache, MSK/managed Kafka or self-managed in lab, OpenSearch, S3, CloudFront, Route53, ALB/NLB, ECR, KMS, Secrets Manager).
- **Networking:** VPC with public/private subnets across AZs; services in private subnets; managed data stores in private subnets; ingress via ALB/CloudFront/WAF.
- **Environments:** local -> dev -> staging -> prod-like (lab). Promotion via CI/CD + GitOps.

## 9. External Integration Boundary (No Vendor Lock-In)

All external systems are integrated using **port/adapter (hexagonal) architecture**:

- **Port (internal):** interface/contract owned by the service, expressed in domain terms (e.g., `PaymentProvider`, `NotificationSender`, `GeocodingProvider`, `ObjectStorage`).
- **Adapter (external):** provider-specific implementation (simulator, AWS, Stripe-like sandbox, Twilio-like simulator, etc.).
- **Composition root:** selects adapter by config/DI; domain/use-case code never imports vendor SDKs.
- **Mapping:** provider request/response payloads mapped at adapter boundary.
- **Reliability:** timeout/retry/circuit-breaker/idempotency/error-translation policies applied at boundary.
- **Testing:** port contract tests run against every adapter; domain tests use fakes.

This ensures simulators can be replaced by real providers later without rewriting domain logic.

## 9. Cross-Cutting Concerns

- **Security:** OAuth2/OIDC-style JWT auth, RBAC, service identity, mTLS in-mesh (later), secrets management, encryption in transit/at rest, audit logging.
- **Observability:** OpenTelemetry SDKs/agents -> Collector -> Prometheus/Grafana/Tempo/Loki.
- **Reliability:** health checks, timeouts, circuit breakers, bulkheads, HPA, PDBs, graceful shutdown.
- **API governance:** versioned REST APIs, OpenAPI specs, Protobuf for internal gRPC, event schemas with versioning.

## 10. Non-Goals (Initial)

- Real payments, real dispatch, or real user PII handling beyond synthetic data.
- Multi-region active-active in early phases (design documented; implementation later/optional).
- Premature service extraction (fraud/pricing/ride may start as modules).
- Service mesh on day 1 (evaluate after baseline Kubernetes networking/observability works).

## 11. Architecture Risks (Summary)

See `docs/ROADMAP.md` and ADRs for detail. Key risks: operational complexity of polyglot stack, local resource consumption, distributed transaction bugs, event schema drift, security misconfiguration, cost overrun in AWS, and accidental vendor lock-in if external SDKs leak into domain code (mitigated by mandatory port/adapter boundaries).

## 12. Approval Gate

No application service implementation begins until this architecture package is reviewed and explicitly approved.
