# Data Architecture

## 1. Principles

- **Database-per-service ownership:** each service owns its schema, migrations, and access credentials.
- **No cross-service table reads/writes.** Integration happens via APIs/events.
- **Polyglot persistence:** choose storage by access pattern, not fashion.
- **Source of truth is explicit:** search/analytics caches/indexes are derived read models.
- **Schema evolution is deliberate:** migrations are versioned, reviewed, and backward-aware.
- **Local dev may co-locate DB engines** for resource efficiency, but logical boundaries remain strict (separate DB/user/schema/credentials).

## 2. Storage Selection Matrix

| Store | Used By | Data Type | Why | Consistency | Notes |
|---|---|---|---|---|---|
| PostgreSQL | Identity, Booking, Payment, Matching (audit), Notification | Transactional relational | ACID, constraints, indexes, mature tooling | Strong (per service) | Default system of record |
| Redis | Gateway, Identity, Booking, Payment, Matching, Location, Search | Cache, idempotency, rate limits, geo, ephemeral state | Low latency, TTL, atomic ops, GEO | Eventual/tunable | Not source of truth except ephemeral location/match state |
| OpenSearch | Search | Search index/read model | Full-text + geo queries, relevance | Eventual | Rebuildable from events/source data |
| ClickHouse | Analytics | Columnar analytical events/aggregates | Fast aggregations over large event volumes | Eventual | Append-oriented ingestion |
| S3-compatible (MinIO/S3) | Analytics, backups, exports | Objects/blobs | Durable, cheap object storage | Strong (object semantics per provider) | Raw event archive, backups |
| MongoDB | None initially | Document | Flexible schema | N/A | Rejected for initial domains; revisit only with ADR if a true document use-case appears |

## 3. Service Data Ownership

### Identity (PostgreSQL)

- Tables: `users`, `user_credentials`, `roles`, `user_roles`, `refresh_tokens`, `auth_audit_events`.
- Concerns: unique email/phone constraints, password hash storage, token rotation, auditability.
- PII: synthetic only; still treated with production discipline (encryption/masking/log redaction).

### Booking (PostgreSQL)

- Tables: `properties`, `property_units`, `availability_slots`, `bookings`, `booking_guests`, `inventory_reservations`, `booking_outbox`.
- Concerns: availability conflicts, idempotent booking creation, state machine (`PENDING_PAYMENT`, `CONFIRMED`, `CANCELLED`, `EXPIRED`, `FAILED`).
- The current transaction stores the pending booking, its idempotency result and the creation event. Cancellation writes its own event. Phase 6 reserves every requested night in the creation transaction. Confirmation retains the allocation. Cancellation or expiry restores availability once.

### Payment (PostgreSQL)

- Tables: `payment_intents`, `payment_transactions`, `refunds`, `ledger_entries`, `payment_outbox`, `provider_webhook_events`.
- Concerns: idempotency keys, immutable ledger entries, reconciliation state, safe retries.
- Rule: money-like records are append-oriented; corrections use compensating records.

Both Booking and Payment enforce [currency v1](../contracts/events/README.md#currency-v1) using service-owned catalogs.

### Matching (Redis today, PostgreSQL planned)

- Planned PostgreSQL tables: `ride_requests`, `ride_offers`, `rides`, `matching_outbox`.
- Redis creates the ride and its driver reservation atomically. Acceptance requires a live offer and a lock owned by that ride. Location owns geo lookups.
- Concerns: offer expiry, duplicate accept prevention, idempotent state transitions.

### Location (Redis)

- Keys/structures: GEOSET for driver positions, TTL keys for heartbeat/presence, stream/list optional for debug.
- Concerns: freshness timestamps, stale-driver eviction, write throughput.
- Durability: intentionally ephemeral; source of location is live driver updates.

### Redis Key and TTL Conventions

- Prefix every key with `ps:<service>:` so local services and environments cannot collide. Do not include raw email, phone, access tokens, or other PII in key names.
- Gateway rate-limit counters use an atomic increment with a 60-second expiry and `ps:api-gateway:rate-limit:` namespace. Redis is authoritative for the shared counter; a store failure rejects the request and makes gateway readiness fail.
- Cache-aside values must have a documented TTL, explicit invalidation trigger, and source-of-truth fallback. Cache keys include a schema/version segment so a changed payload can be invalidated without scanning unrelated services.
- Booking and Payment store idempotency results and request fingerprints in `idempotency_records` in their respective PostgreSQL databases. Redis caches committed results for 300 seconds; a miss or outage falls back to PostgreSQL.
- Identity stores hashed refresh tokens in PostgreSQL and rotates them on use. Refresh tokens expire after 30 days; access tokens expire after 15 minutes.
- Location positions are freshness-bounded and ephemeral. Presence expires after a short heartbeat window; the GEO index must periodically remove members whose presence key has expired.
- Matching uses five-minute Redis ride state and atomic offer and driver locks with 30-second expiry. Expiry is part of the state machine; durable booking and payment data stays in PostgreSQL.
- Redis values must not become the only copy of durable domain data. Every service documents behavior during Redis outage and recovery.

### Search (OpenSearch)

- Indexes: `listings_v2`, `drivers_v1` (optional), `suggestions_v1`.
- Concerns: denormalized read models, idempotent indexing, versioned index mappings, reindex strategy.
- `listings_v2` requires a supported currency and positive integer minor units up to 9007199254740991. Reindex v1 only with source-verified currencies. `city_normalized` is an adapter-owned keyword field; callers cannot supply it. Listing writes invalidate the `ps:search:cache:v2:` Redis epoch. Search results expire after 30 seconds; Redis failures fall back to OpenSearch and are logged. OpenSearch failure makes readiness fail and search/index calls return `503`.

The Kafka worker projects booking states into `booking_state_v1` by booking ID. External revisions prevent a delayed creation event from overwriting cancellation. Listing inventory is independent of this projection.

### Notification (PostgreSQL + queue)

- The `notifications` primary key is the event ID. Each row serves as an inbox record and dispatch job. `notification_attempts` records each attempt. Templates and preferences remain future extensions.
- RabbitMQ carries persistent dispatch jobs. PostgreSQL schedules retries and tracks terminal outcomes.
- Concerns: dedupe, retry/backoff, DLQ, provider simulator outcomes.

### External Integration Data Rule

Provider-specific IDs/status payloads may be stored only as controlled integration metadata (adapter-mapped fields), never as domain-primary keys. Domain models remain provider-neutral.

### Analytics (ClickHouse + S3)

- Tables: `domain_events_raw`, `booking_daily`, `payment_daily`, `ride_daily`, ingestion checkpoints.
- `domain_events_raw` appends event envelopes to a monthly-partitioned `ReplacingMergeTree` ordered by immutable `event_id`. Replayed IDs may leave duplicate raw rows until merges; report reads use `FINAL` to count one row per ID.
- S3: raw event archive/backfill source.
- Concerns: idempotent inserts, replay/backfill, schema evolution.

## 4. Data Consistency Model

| Workflow | Consistency | Mechanism |
|---|---|---|
| User registration/login state | Strong within Identity | PostgreSQL transaction |
| Booking creation + inventory hold | Strong within Booking | PostgreSQL transaction + constraints |
| Booking confirmation after payment | Eventual across services | Saga + domain events + idempotency |
| Payment capture/refund record | Strong within Payment | PostgreSQL transaction + ledger append |
| Search index update | Eventual | Kafka consumer + idempotent upsert |
| Notification delivery | Eventual/at-least-once | Queue/Kafka consumer + dedupe |
| Analytics aggregates | Eventual | Stream ingestion + replayable events |
| Location proximity view | Eventual / freshness-bound | Redis geo + timestamps/TTL |

## 5. Transaction & Messaging Patterns

### Transactional Outbox

Phase 5 implements this in Booking and Payment. Matching remains a future producer.

1. Business change and outbox row written in same DB transaction.
1. Outbox publisher reads unpublished rows.
1. Event published to Kafka.
1. Outbox row marked published (or publish checkpoint advanced).

This prevents "DB committed but event lost" and "event published but DB rolled back" classes of bugs.

### Saga (Booking-Payment)

See the [implementation and verification guide](SAGA.md).

- Booking creates reservation (`PENDING_PAYMENT`).
- Payment processes intent.
- On `payment.authorized` -> Booking confirms.
- On `payment.failed`/timeout -> Booking cancels/expires and releases inventory. Payment closes the saga and voids an outstanding authorization.
- Compensating actions are explicit and idempotent.

### Idempotency

- API-level idempotency keys for create booking/payment endpoints.
- Consumer-level dedupe table/key (`event_id` / inbox processed) for Kafka consumers.
- Natural idempotency where possible (state transition guards).

## 6. Schema & Migration Rules

- Migrations live in each service (`migrations/` or equivalent).
- Forward-only migrations in shared environments; rollback via compensating migration or restore plan.
- No destructive column/table removal without compatibility window.
- Every schema change includes: purpose, backward compatibility note, rollout/rollback plan.
- Index changes reviewed for lock/performance impact.

## 7. Data Lifecycle

| Data | Retention (initial) | Archive/Delete |
|---|---|---|
| Auth audit events | 90 days hot (lab) | archive to S3 |
| Bookings/payments/ledger | retain (lab) | backup; deletion policy documented |
| Location updates | minutes/hours | TTL expiry |
| Notification attempts | 30-90 days | archive/delete by policy |
| Raw domain events (analytics) | retain in Kafka per config; archive to S3 | replay/backfill source |
| Search index | rebuildable | can be dropped/rebuilt |

## 8. Backup & Recovery (Target)

- PostgreSQL: logical backups + PITR/WAL archiving concept (cloud RDS snapshots/PITR).
- Redis: snapshot/AOF for learning; treated as rebuildable cache except documented ephemeral cases.
- OpenSearch: snapshots.
- ClickHouse: backups/part exports; raw events in S3 enable rebuild.
- S3: versioning/lifecycle policies.
- RTO/RPO targets defined in `docs/DISASTER_RECOVERY.md`.

## 9. Data Security

- TLS in transit for all DB/broker connections (where supported; mandatory in cloud/prod-like).
- Encryption at rest (cloud-managed KMS; local disk encryption noted).
- Separate DB credentials per service.
- Least-privilege DB roles.
- No secrets in code/git.
- PII/secrets redacted from logs.
- Audit trail for identity/payment/booking state changes.
