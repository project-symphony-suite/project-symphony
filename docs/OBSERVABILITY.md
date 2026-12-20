# Observability Architecture

## 1. Goals

Observability must answer:

- What is happening now?
- What changed?
- Where is the failure?
- Who/what is affected?
- Is the system meeting SLOs?

## 2. Pillars

### Logs

- Structured JSON logs.
- Required fields: `timestamp`, `level`, `service`, `env`, `correlation_id`, `trace_id` (if available), `span_id` (if available), `event`, `error_code`, `details`.
- No secrets/PII in logs.
- Centralized in Loki (local) / CloudWatch+Loki or equivalent (cloud).

### Metrics

- Prometheus format metrics.
- Service-level RED: Rate, Errors, Duration.
- Infrastructure USE: Utilization, Saturation, Errors.
- Business metrics: bookings created/confirmed/failed, payment success/failure, match latency, notification delivery.

### Traces

- OpenTelemetry instrumentation.
- W3C trace context propagation across HTTP/gRPC/events where possible.
- Export via OTEL Collector to Tempo/Jaeger.

## 3. Instrumentation Standards

- Every service exposes `/health` (liveness) and `/ready` (readiness).
- Every service exposes `/metrics` (or OTEL-exported metrics endpoint).
- Every inbound request gets/propagates correlation ID.
- Every DB/broker/external call is traced.
- Log levels used consistently: DEBUG/INFO/WARN/ERROR.

## 4. Key Metrics (Initial)

| Area | Metric | Why |
|---|---|---|
| Gateway | request rate, 4xx/5xx, latency p50/p95/p99 | Edge health |
| Identity | login success/failure, token refresh errors | Auth health |
| Booking | create/confirm/cancel counts, saga failures | Core workflow |
| Payment | auth/capture/refund success/failure, timeout count | Financial workflow |
| Search | query latency, indexing lag, error rate | Discovery quality |
| Matching | match time, unmatched rate, offer timeout rate | Ride efficiency |
| Location | updates/sec, stale driver count, WS connections | Realtime health |
| Notification | send success/failure, queue depth, DLQ count | Delivery reliability |
| Kafka | consumer lag, publish failures, retry count | Event pipeline |
| DB | connections, slow queries, deadlocks, replication lag | Data health |

## 5. Dashboards

- System overview (golden signals).
- Service dashboards (per service RED/USE).
- Kafka/queue dashboard (lag, DLQ, throughput).
- DB dashboard (connections, latency, locks).
- Business workflow dashboard (booking/payment/ride funnel).
- Infra/K8s dashboard (pods, restarts, CPU/memory).

## 6. Alerts (Initial)

| Alert | Condition | Severity |
|---|---|---|
| Service down | health/ready failing > 2m | high |
| High 5xx rate | > threshold for 5m | high |
| High latency | p95 above SLO for 10m | medium/high |
| Kafka consumer lag | lag growing > threshold | high |
| DLQ growth | > 0 sustained / spike | medium/high |
| DB connection saturation | > 80-90% pool | high |
| Disk/volume saturation | > 85% | high |
| Payment/booking failure spike | anomaly threshold | high |

## 7. SLI/SLO (Initial Lab Targets)

| Service/Flow | SLI | Initial SLO |
|---|---|---|
| Gateway availability | successful responses / total | 99.5% lab |
| Booking create API | p95 latency | < 500ms local/lab target |
| Payment intent API | p95 latency | < 500ms |
| Search query | p95 latency | < 700ms |
| Event processing | success within 5m | 99% |
| Notification delivery (simulated) | success within 2m | 99% |

SLOs are learning targets, not contractual SLAs.

## 8. Runbooks & Incident Response

Each alert should map to a runbook with:

- meaning,
- likely causes,
- checks (logs/metrics/traces/DB),
- mitigation,
- escalation/next steps.

Incident review template: timeline, impact, root cause, contributing factors, detection, recovery, action items.
