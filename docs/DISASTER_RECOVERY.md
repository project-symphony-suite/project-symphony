# Disaster Recovery & Resilience Plan

## 1. Purpose

Define how Project Symphony survives failures, loses minimal data, and recovers predictably. This is a learning-focused but production-style DR plan.

## 2. Principles

- Define RTO/RPO before relying on a system.
- Backups are useless until restores are tested.
- Prefer automated recovery; document manual runbooks.
- Isolate blast radius (bulkheads, namespaces, AZs).
- Use synthetic data only for drills.

## 3. RTO/RPO Targets (Initial Lab)

| Component | RPO (lab target) | RTO (lab target) | Notes |
|---|---:|---:|---|
| PostgreSQL (Identity/Booking/Payment) | 5-15 min (PITR target) | 30-60 min | Strongest durability requirement |
| Redis | 0-5 min or acceptable loss | 10-20 min | Mostly cache/ephemeral; rebuildable |
| Kafka | 0 (committed log) / topic config dependent | 30-60 min | Depends on cluster mode |
| OpenSearch | 15-60 min | 30-90 min | Rebuildable from source/events |
| ClickHouse | 15-60 min | 30-90 min | Raw archive in S3 enables rebuild |
| S3/MinIO objects | near 0 | 15-30 min | Versioning/lifecycle |
| Stateless services | 0 | 5-15 min | Redeploy from image |

These are lab targets; production targets require business decision and cost trade-off.

## 4. Backup Strategy

### PostgreSQL

- Logical backups (`pg_dump`) on schedule for local/dev learning.
- WAL archiving/PITR concept; RDS automated snapshots + PITR in AWS.
- Per-service DB backup/restore procedures.
- Verify backup integrity with periodic restore drills.

### Redis

- RDB/AOF configured for learning; understand durability trade-offs.
- Treat as cache; rebuild procedures documented.

### Kafka

- Topic replication factor >=3 in prod-like; ISR awareness.
- Retention/compaction policy per topic.
- Mirror/archive critical events to S3 (analytics/raw).

### OpenSearch

- Snapshot repository (S3/MinIO).
- Index templates/versioning for rebuild.

### ClickHouse

- Backups/part exports; raw event archive as source of reconstruction.

### Config/Secrets/IaC

- Git is source of truth for code/manifests/Terraform.
- Secrets stored in secret manager; rotation/recovery documented.

## 5. Failure Scenarios & Response

| Scenario | Expected System Behavior | Recovery |
|---|---|---|
| Single service pod crash | Restarted by K8s; readiness removes from LB | Auto restart; investigate logs |
| DB unavailable | Services fail fast with clear errors; no data corruption | Restore DB/service connection; retry safely |
| Redis unavailable | Cache miss fallback where safe; rate-limit/idempotency degraded modes documented | Restart Redis; warm cache |
| Kafka broker down | Producers retry/outbox retains; consumers pause/rebalance | Broker recovery; monitor lag |
| Duplicate event delivery | No double side effects | Idempotent consumer dedupe |
| Payment timeout | Booking remains pending; compensation/expiry workflow | Reconcile status; saga compensation |
| Bad deployment | Errors/latency spike detected | Rollback to previous image |
| AZ failure | Traffic shifts to healthy AZ resources | Multi-AZ infra + autoscaling |
| Region failure (design) | Failover to secondary region (future) | DNS failover, replicated data, runbook |

## 6. DR Drills

Required drills (progressive):

- Restore PostgreSQL from backup.
- Rebuild OpenSearch index from events/source.
- Replay Kafka events into analytics.
- Simulate service crash and recovery.
- Simulate node/AZ failure in local K8s/AWS design exercise.
- Execute rollback after faulty deployment.

For each drill record: RTO/RPO achieved, gaps, action items.

### Phase 4 local restore drill (2026-12-21)

The drill used synthetic records and disposable targets. It verified local logical backup/export and restore behavior; it does not establish production RPO/RTO or replace managed snapshots.

**PostgreSQL:** Created `phase4_restore_source` and empty `phase4_restore_target` databases in the local Compose PostgreSQL container. Created `drill_record` in the source with `('synthetic-1', 'restore-check')`, wrote a custom-format dump with `pg_dump -Fc`, restored with `pg_restore --no-owner` into the target, and queried `SELECT id || ':' || payload FROM drill_record`. The restored result was `synthetic-1:restore-check`. Both temporary databases and the dump file were removed.

```sh
docker exec project-symphony-postgres-1 pg_dump -Fc -U symphony -d phase4_restore_source > /tmp/phase4_restore_source.dump
docker exec -i project-symphony-postgres-1 pg_restore --no-owner -U symphony -d phase4_restore_target < /tmp/phase4_restore_source.dump
docker exec project-symphony-postgres-1 psql -U symphony -d phase4_restore_target -Atc "SELECT id || ':' || payload FROM drill_record"
```

**OpenSearch:** Created a temporary strict-mapped source index and synthetic document `synthetic-1`, exported it with `_search`, created a clean target index with the same mapping, replayed the document by its original `_id`, and compared `_source` exactly (`{"label":"restore-check"}`). Both temporary indexes were deleted. This export/replay drill verifies rebuild behavior. The Compose OpenSearch image has no configured snapshot repository, so native snapshot/restore remains a future infrastructure setup item.

## 7. Incident Severity (Lab)

| Sev | Example | Response |
|---|---|---|
| SEV-1 | Data loss risk, total outage, payment integrity issue | Stop changes, mitigate, preserve evidence |
| SEV-2 | Major workflow degraded (booking/payment/matching) | Mitigate, rollback/failover, comms |
| SEV-3 | Partial/non-critical degradation | Fix in normal priority |
| SEV-4 | Minor issue/no user impact | Backlog |

## 8. Runbook Minimum Contents

- Detection signal.
- Impact scope.
- Immediate safety checks.
- Diagnosis commands/queries.
- Mitigation options.
- Rollback/recovery steps.
- Verification after recovery.
- Evidence to capture.
