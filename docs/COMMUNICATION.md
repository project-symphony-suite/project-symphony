# Communication Architecture

## 1. Principles

- **Synchronous** for immediate user-facing queries/commands where a response is required now.
- **Asynchronous** for cross-domain side effects, integration, fan-out, and long-running workflows.
- **No distributed transaction across service DBs.** Use sagas and outbox.
- **At-least-once delivery is assumed.** Consumers must be idempotent.
- **Contracts are explicit and versioned.** No undocumented payloads.
- **Timeouts everywhere.** No unbounded waits.

## 2. Communication Styles

| Style | Technology | Used For | Rules |
|---|---|---|---|
| External REST | HTTP/JSON + OpenAPI | Client -> Gateway, Gateway -> services | Versioned `/v1`; validate input; idempotency keys on creates |
| Internal gRPC | Protobuf over HTTP/2 | Low-latency internal calls (Location/Matching, selected paths) | Strongly typed contracts; deadlines required |
| WebSocket | WS over HTTP(S) | Real-time ride/location/notification updates | Auth on connect; heartbeat/ping; reconnect support |
| Domain events | Kafka | State change propagation, analytics, search indexing | Outbox publisher; schema version; event IDs |
| Work queue | RabbitMQ (or Redis Streams) | Notification dispatch/retries | Ack after durable handling; DLQ; backoff |

## 3. Service Interaction Matrix

| Producer/Caller | Consumer/Callee | Pattern | Contract | Failure Handling |
|---|---|---|---|---|
| Client | API Gateway | REST/WS sync | OpenAPI | Rate limit, auth errors, 4xx/5xx |
| API Gateway | Identity | REST sync | OpenAPI | Timeout, circuit breaker, fallback to JWT claims when safe |
| API Gateway | Booking | REST sync | OpenAPI | Timeout, retry only safe GETs, idempotency for POST |
| API Gateway | Payment | REST sync | OpenAPI | No blind retries on non-idempotent ops |
| API Gateway | Search | REST sync | OpenAPI | Degrade gracefully (empty/partial results) |
| API Gateway | Matching | REST sync | OpenAPI | Timeout, user-facing pending state |
| API Gateway | Location | REST/WS | OpenAPI/proto/WS schema | Backpressure, stale-data tolerance |
| Booking | Kafka | async event | Event schema | Outbox + retry publisher |
| Payment | Kafka | async event | Event schema | Outbox + retry publisher |
| Matching | Kafka | async event | Event schema | Outbox + retry publisher |
| Kafka | Search | async consume | Event schema | Idempotent upsert, retry, DLQ |
| Kafka | Notification | async consume | Event schema | Idempotent dedupe, retry, DLQ |
| Kafka | Analytics | async consume | Event schema | Idempotent insert/checkpoint, replay |
| Matching | Location | gRPC/REST sync | Protobuf/OpenAPI | Deadline, fallback candidate set |
| Notification | Provider simulators (via Email/Sms/Push ports) | async/sync call | internal adapter contract | Retry/backoff, DLQ, circuit breaker; no vendor SDK in domain |
| Payment | Payment gateway simulator (via PaymentProvider port) | async/sync call | internal adapter contract | Timeout/idempotency/error mapping; swappable adapter |

## 4. Event Design

### Event envelope (standard)

All events include:

- `event_id` (UUID/ULID)
- `event_type` (e.g., `booking.confirmed`)
- `event_version`
- `occurred_at` (UTC RFC3339)
- `producer` (service name)
- `correlation_id`
- `causation_id` (optional)
- `tenant_id`/environment (optional, lab default)
- `aggregate_type` / `aggregate_id`
- `payload` (versioned)

### Initial event catalog

The table below describes the target architecture. The [event catalog](../contracts/events/README.md) lists the current events, their precise routing and their retention windows. Payment events reach Analytics and Notification. Phase 6 adds the [saga](SAGA.md) with confirmation, expiry and reversal. Booking consumes payment outcomes and Payment consumes booking changes.

| Event | Producer | Consumers | Purpose |
|---|---|---|---|
| `identity.user.created` | Identity | Analytics, Notification | Welcome flow, analytics |
| `booking.created` | Booking | Payment, Search, Notification, Analytics | Authorize a quoted booking and project pending state |
| `booking.confirmed` | Booking | Search, Notification, Analytics | Confirmation fan-out |
| `booking.cancelled` | Booking | Payment, Search, Notification, Analytics | Close the saga and reverse an outstanding authorization |
| `payment.authorized` | Payment | Booking, Analytics, Notification | Confirm booking |
| `payment.failed` | Payment | Booking, Analytics, Notification | Trigger compensation |
| `booking.expired` | Booking | Payment, Search, Notification, Analytics | Release inventory and close authorization |
| `payment.voided` | Payment | Booking, Analytics, Notification | Record reversal of authorization |
| `payment.refunded` | Payment | Booking, Analytics, Notification | Refund lifecycle |
| `ride.requested` | Matching/Ride | Analytics, Notification | Ride workflow |
| `ride.matched` | Matching | Notification, Analytics | Driver/rider update |
| `ride.completed` | Ride/Matching | Payment, Analytics, Notification | Fare capture/report |
| `driver.location.updated` (optional) | Location | Analytics (sampled) | High volume; sample/aggregate only |

### Event rules

- Events are immutable facts.
- Schemas evolve compatibly (additive fields preferred).
- Breaking schema changes require new event version/type.
- Consumers ignore unknown additive fields.
- Producers never publish sensitive secrets/credentials.

## 5. REST/gRPC Conventions

- REST resources are noun-based; actions only where necessary (`/cancel`, `/refresh`).
- Use standard HTTP status codes.
- Error response shape (planned): `error.code`, `error.message`, `error.details`, `correlation_id`.
- Pagination: cursor-based for lists where growth expected.
- Idempotency-Key header for POST create/payment operations.
- gRPC methods use deadlines and explicit error codes; no infinite retries.

## 6. Reliability Patterns

| Concern | Pattern |
|---|---|
| Lost events | Transactional outbox |
| Duplicate messages | Idempotent consumers + dedupe keys |
| Slow dependency | Timeout + circuit breaker |
| Transient failure | Retry with exponential backoff + jitter (safe ops only) |
| Poison message | DLQ after bounded retries |
| Consumer lag | Metrics/alerts, scaling consumers |
| Overload | Rate limiting, backpressure, queue bounds |
| Schema drift | Versioned contracts + CI validation |

## 7. Real-Time Communication

- WebSocket channels: ride status, driver location (filtered), in-app notifications.
- Gateway authenticates WS connection at handshake/token refresh.
- Heartbeats/pings detect dead connections.
- Reconnect uses last-known sequence/timestamp where applicable.
- Location updates are rate-limited/sampled to avoid fan-out overload.

## 8. Contract Governance

- OpenAPI specs in `contracts/openapi/` are source for external/internal REST contracts.
- Protobuf in `contracts/protobuf/`.
- Event schemas in `contracts/events/`.
- CI validates schema linting, backward compatibility (where configured), and generated client compatibility.
- Contract changes require ADR when breaking or cross-service impactful.
