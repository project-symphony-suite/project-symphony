# Service Catalog

This catalog defines the initial deployable services, ownership, interfaces, and dependencies. It is the source of truth for service boundaries.

The interfaces below include design targets. Check the service READMEs and [current authentication baseline](SECURITY.md) for implemented routes. The ride sequence diagram includes future WebSocket and Kafka delivery.

## Ownership Rules

- **External integration rule (no vendor lock-in):** any third-party/provider integration (payment gateway, SMS/email/push, maps/geocoding, object storage, etc.) is accessed via an internal port/interface owned by the service. Provider SDKs/HTTP specifics live in adapters. Domain/use-case code must not import vendor SDKs or provider types. Simulators are adapters.

- Each service owns its API, domain logic, data schema, migrations, and runbook.

- No service reads/writes another service's database directly.

- Cross-service data access happens via REST/gRPC APIs or consumed domain events.

- Contracts are versioned and stored under `contracts/`.

- Every service exposes health/readiness endpoints, metrics, and structured logs.

## Summary Matrix

| Service | Language | Context | Primary Data Store | Sync Interfaces | Async Interfaces | Depends On |
|---|---|---|---|---|---|---|
| api-gateway | TypeScript / Node.js | Edge Access | Redis (rate limit/cache only) | REST, WebSocket | Publishes minimal telemetry/events if needed | Identity, Booking, Payment, Search, Matching, Location, Notification |
| identity-service | Go | Identity & Access | PostgreSQL | REST (gRPC internal optional) | Publishes `User*` events | PostgreSQL, Redis |
| booking-service | Java / Kotlin | Booking/Inventory | PostgreSQL | REST | Publishes/consumes booking/payment events | PostgreSQL, Kafka, Redis, Payment (workflow) |
| payment-service | Java / Kotlin | Payments | PostgreSQL | REST (internal) | Publishes/consumes payment events | PostgreSQL, Kafka, Redis |
| search-service | Python | Discovery | OpenSearch | REST | Consumes listing/booking/driver events | OpenSearch, Kafka, Redis |
| matching-service | Go | Ride Matching | PostgreSQL (audit) + Redis (state) | REST/gRPC | Publishes/consumes ride/match events | Redis, PostgreSQL, Location, Kafka |
| location-service | Rust | Real-Time Location | Redis (geo/ephemeral) | gRPC/REST, WebSocket feed | Optional location events | Redis, Kafka (optional) |
| notification-service | TypeScript / Node.js | Messaging | PostgreSQL | REST (internal/admin) | Consumes domain events; dispatch queue | PostgreSQL, Kafka/RabbitMQ, provider simulators |
| analytics-service | Python | Analytics/Reporting | ClickHouse | REST (reports) | Consumes domain events | Kafka, ClickHouse, S3 |

______________________________________________________________________

## 1. API Gateway

- **Responsibility:** External API entry point; request validation, auth verification, rate limiting, routing, response shaping, WebSocket termination.
- **Does not own:** any domain data.
- **Inbound:** Client HTTPS REST, WebSocket.
- **Outbound:** REST/gRPC to internal services.
- **Data:** Redis for rate limits, short-lived cache, connection metadata.
- **Key endpoints (planned):** `/health`, `/ready`, `/v1/auth/*` (proxy), `/v1/listings/*`, `/v1/bookings/*`, `/v1/payments/*`, `/v1/search/*`, `/v1/rides/*`, `/v1/ws`.
- **Security:** TLS termination (at edge/LB), JWT validation, CORS, request size limits, rate limits.
- **Failure behavior:** return controlled errors; circuit-break upstreams; degrade non-critical composition.

## 2. Identity Service

- **Responsibility:** user registration/login, credential handling, token issuance/refresh, roles/permissions, profile management.
- **Owns:** users, credentials (hashed), roles, sessions/refresh-token metadata, audit-relevant identity events.
- **Inbound:** REST from gateway; internal service calls for user validation where needed.
- **Outbound:** `identity.user.created`, `identity.user.updated` events.
- **Data:** PostgreSQL (source of truth), Redis (token blacklist/session/rate limit assist).
- **Key endpoints:** `/health`, `/ready`, `/v1/auth/register`, `/login`, `/refresh`, `/logout`, `/v1/users/me`, `/v1/users/{id}` (admin/internal).
- **Notes:** Passwords hashed with Argon2/bcrypt (decision in ADR); JWT access tokens short-lived; refresh tokens rotated.

## 3. Booking Service

- **Responsibility:** listing inventory/availability (initially), booking lifecycle, idempotent reservation creation, booking state machine, saga orchestration for booking-payment flow.
- **Owns:** properties/listings, availability/calendar, bookings, booking items, outbox events.
- **Inbound:** REST from gateway; payment events from Kafka.
- **Outbound:** `booking.created`, `booking.confirmed`, `booking.cancelled`, `booking.expired`, `inventory.reserved/released`.
- **Data:** PostgreSQL (transactional), Redis (idempotency keys, short locks/cache).
- **Key endpoints:** `/v1/listings`, `/v1/listings/{id}`, `/v1/listings/{id}/availability`, `/v1/bookings`, `/v1/bookings/{id}`, `/v1/bookings/{id}/cancel`.
- **Consistency:** ACID for local booking/inventory transaction; saga for booking-payment; outbox for event publishing.

## 4. Payment Service

- **Responsibility:** payment intent lifecycle, capture/refund, idempotent payment processing, transaction ledger records. External payment gateway access is through a `PaymentProvider` port (simulator adapter in lab).
- **Owns:** payment intents, transactions, refunds, ledger entries, provider webhook/event records.
- **Inbound:** REST/internal commands; booking events/commands.
- **Outbound:** `payment.authorized`, `payment.failed`, `payment.refunded`, `payment.settled` (simulated).
- **Data:** PostgreSQL (ledger/transactions), Redis (idempotency).
- **Key endpoints:** `/v1/payments/intents`, `/v1/payments/{id}`, `/v1/payments/{id}/refund`, `/v1/payments/webhooks/simulated`.
- **Notes:** No real money. All provider calls go to a simulator adapter with configurable latency/failure. Domain logic depends only on `PaymentProvider` port; provider adapter is swappable via config/DI (no vendor lock-in).

## 4a. External Integration Ports (Cross-Service Pattern)

| Port (internal) | Owning Service | Default Adapter (lab) | Future Adapter Examples | Notes |
|---|---|---|---|---|
| `PaymentProvider` | Payment Service | `SimulatedPaymentGatewayAdapter` | Stripe/Adyen sandbox adapter | auth/capture/refund/webhook mapping |
| `EmailSender` | Notification Service | `SimulatedEmailAdapter` | SES/SendGrid adapter | provider-neutral message model |
| `SmsSender` | Notification Service | `SimulatedSmsAdapter` | SNS/Twilio adapter | provider-neutral message model |
| `PushSender` | Notification Service | `SimulatedPushAdapter` | FCM/APNS adapter | device token abstraction |
| `GeocodingProvider` | Location/Search (as needed) | `SimulatedGeocodingAdapter` | Maps provider adapter | lat/lng/address normalization |
| `ObjectStorage` | Analytics/Backup components | `MinioS3Adapter` | AWS S3 adapter | S3-compatible interface preferred |

## 5. Search Service

- **Responsibility:** search and discovery read model for listings and ride-related searchable entities.
- **Owns:** search indexes/read models only (not source of truth).
- **Inbound:** REST query API; Kafka domain events.
- **Outbound:** none (read model).
- **Data:** OpenSearch (index), Redis (query cache).
- **Key endpoints:** `/v1/search/listings`, `/v1/search/suggest`, `/v1/search/health`.
- **Notes:** Eventually consistent. Reindex/rebuild supported from source events/snapshots.

## 6. Matching Service

- **Responsibility:** rider-driver matching, candidate selection, offer lifecycle, timeouts/retries.
- **Owns:** match requests, offers, assignment state, audit records.
- **Inbound:** REST/gRPC from gateway/ride flow; driver availability/location signals.
- **Outbound:** `ride.match.requested`, `ride.match.offered`, `ride.matched`, `ride.match.failed` events.
- **Data:** Redis (hot matching state/geo candidates), PostgreSQL (durable audit/state).
- **Key endpoints:** `/v1/rides/request`, `/v1/rides/{id}`, `/v1/rides/{id}/accept`, `/v1/rides/{id}/cancel`.
- **Notes:** Latency-sensitive; uses timeouts and deterministic fallback when no driver found.

## 7. Location Service

- **Responsibility:** ingest driver location updates, maintain recent geo state, answer proximity queries.
- **Owns:** ephemeral location state, presence/heartbeat state.
- **Inbound:** gRPC/REST ingestion; WebSocket location stream.
- **Outbound:** optional location events; realtime updates to connected clients.
- **Data:** Redis GEO/TTL structures; no long-term source-of-truth DB initially.
- **Key endpoints:** `/v1/location/update`, `/v1/location/nearby`, `/v1/location/stream` (WS).
- **Notes:** Optimized for write-heavy, low-latency updates; stale data tolerated with explicit freshness rules.

## 8. Notification Service

- **Responsibility:** consume domain events and deliver email/SMS/push/in-app notifications via provider-neutral ports.
- **Owns:** notification templates/records, delivery attempts, user notification preferences (or references identity).
- **Inbound:** Kafka events; internal REST for admin/test.
- **Outbound:** calls to `EmailSender`/`SmsSender`/`PushSender` adapters (simulator adapters in lab); `notification.sent/failed` events (optional).
- **Data:** PostgreSQL (records/preferences), RabbitMQ or Redis Streams (dispatch/retry queue) — decision finalized in ADR.
- **Key endpoints:** `/v1/notifications`, `/v1/notifications/preferences`, `/health`.
- **Notes:** Idempotent consumers; dead-letter queue for poison messages. Provider adapters implement retry/error mapping; domain never depends on vendor SDKs.

## 9. Analytics Service

- **Responsibility:** ingest domain events into analytical store, produce aggregates/reports.
- **Owns:** analytical tables/materialized views, ingestion checkpoints.
- **Inbound:** Kafka consumers.
- **Outbound:** none (reports API/read-only).
- **Data:** ClickHouse (analytics), S3-compatible storage (raw event archive).
- **Key endpoints:** `/v1/reports/bookings`, `/v1/reports/payments`, `/v1/reports/rides`, `/health`.
- **Notes:** Eventual consistency acceptable; supports replay/backfill.

## Dependency Rules

- Gateway may call domain services; domain services should not call gateway.
- Identity is a foundational dependency but should not become a synchronous bottleneck for every request (prefer JWT local validation).
- Booking and Payment communicate via saga/events; avoid tight synchronous coupling for final confirmation.
- Search/Analytics/Notification are downstream consumers and must not block source-domain transactions.
- Location serves Matching with low-latency reads; Matching tolerates stale/missing location by fallback.

## Contract Locations (planned)

- REST/OpenAPI: `contracts/openapi/<service>.yaml`
- gRPC/Protobuf: `contracts/protobuf/<service>/*.proto`
- Events: `contracts/events/<domain>/*.json` (or Avro/Protobuf schema per ADR)
