# Infrastructure Architecture

## 1. Purpose

This document defines the infrastructure learning path and target design for local, Kubernetes, and AWS environments. Infrastructure is learned hands-on: every resource must be explained before provisioning, and no paid/public infrastructure changes happen without explicit approval.

## 2. Environments

| Environment | Purpose | Platform | Approval Needed |
|---|---|---|---|
| Local Dev | Build/debug/learn fast | Docker Compose on Linux | No (local only) |
| Local K8s | Learn orchestration | kind/minikube | No (local only) |
| Dev/Staging (Cloud) | Integration/production-like testing | AWS (Terraform-managed) | Yes (paid resources) |
| Prod-like (Lab) | Full operational practice | AWS (Terraform-managed) | Yes (paid resources/public exposure) |

## 3. Local Development Infrastructure (Phase 2+)

### Core dependencies (Docker Compose)

- PostgreSQL (one engine, separate DBs/users per service) — transactional stores.
- Redis — cache/rate limit/idempotency/geo.
- Kafka + Zookeeper/KRaft (KRaft preferred) + Kafka UI — event backbone.
- RabbitMQ + management UI — notification/work queue.
- OpenSearch + Dashboards (optional) — search index.
- ClickHouse — analytics.
- MinIO — S3-compatible object storage.
- OpenTelemetry Collector — telemetry ingestion/export.
- Prometheus — metrics.
- Grafana — dashboards.
- Loki — logs via OTLP from the OpenTelemetry Collector (no separate Promtail container).
- Tempo or Jaeger — traces.

### Local rules

- All services bind to localhost unless explicitly needed.
- Use `.env.example`; never commit real secrets.
- Resource limits in Compose where possible.
- Named volumes for persistence; documented reset commands.
- `make`/task targets for up/down/logs/reset/test.

See [LOCAL_DEVELOPMENT.md](LOCAL_DEVELOPMENT.md) for the implemented Compose profiles, ports, local credentials, resource limits, verification, and reset procedure.

## 4. Target AWS Architecture (High Level)

### Network

- 1 VPC per environment (e.g., `10.0.0.0/16`).
- 3 AZs for HA design (minimum 2 in constrained lab).
- Public subnets: ALB, NAT Gateway, bastion (if used).
- Private app subnets: EKS worker nodes/services.
- Private data subnets: RDS, ElastiCache, MSK/OpenSearch (managed) or self-managed nodes.
- Internet Gateway for public ingress.
- NAT Gateway for private egress (cost-aware; can use single NAT in lab).
- Route tables explicit per subnet tier.
- Security Groups: least-privilege ingress/egress.
- NACLs: coarse stateless controls.

### Compute

- EKS for orchestration (primary learning target).
- EC2 node groups (managed) initially; consider Fargate selectively.
- ECR for container images.

### Data

- RDS PostgreSQL (Multi-AZ for prod-like; single-AZ for cost lab with ADR).
- ElastiCache Redis (replication in prod-like).
- MSK (Kafka) or self-managed Kafka on K8s for lab (cost trade-off documented).
- OpenSearch managed or self-managed (cost trade-off).
- S3 for artifacts/archives/backups.
- ClickHouse self-managed on K8s initially (managed alternatives evaluated).

### Edge

- Route 53 for DNS.
- CloudFront for CDN (selected static/cacheable paths).
- AWS WAF on ALB/CloudFront.
- ACM for TLS certificates.
- ALB for HTTP/HTTPS ingress; NLB only if needed for TCP/WS specifics.

### Security/ops

- IAM roles (IRSA for K8s pods), least privilege.
- KMS for encryption keys.
- Secrets Manager/SSM Parameter Store for secrets.
- CloudWatch for AWS-native logs/metrics/alarms.
- VPC Flow Logs.

## 5. Networking Design

| Source | Destination | Port/Protocol | Purpose |
|---|---|---|---|
| Internet | CloudFront/WAF/ALB | 443/TCP | Public HTTPS |
| ALB | Gateway service/pods | app port/TCP | Ingress routing |
| Gateway | Internal services | HTTP/gRPC ports | Service calls |
| Services | PostgreSQL | 5432/TCP | DB access |
| Services | Redis | 6379/TCP | Cache/state |
| Services | Kafka | 9092/9094/TCP | Events |
| Services | RabbitMQ | 5672/5671/TCP | Queue |
| Services | OpenSearch | 9200/TCP | Search |
| Services | ClickHouse | 8123/9000/TCP | Analytics |
| Services | OTEL Collector | 4317/4318 | Telemetry |
| Private subnets | NAT/Internet | 443/TCP | Updates, APIs (controlled) |

Rules:

- No direct public access to DB/broker/admin UIs.
- Admin UIs only via port-forward/VPN/bastion in controlled setups.
- DNS private resolution inside VPC.

## 6. Infrastructure as Code (Terraform)

### Structure (planned)

```
infrastructure/terraform/
  modules/
    network/
    eks/
    rds/
    elasticache/
    s3/
    ecr/
    iam/
    observability/
  envs/
    dev/
    staging/
    prod-like/
```

### Rules

- Remote state with locking (S3 + DynamoDB) for cloud envs.
- No manual console drift; import/document exceptions.
- Plan before apply; approval before apply/destroy.
- Tag all resources: `project`, `env`, `owner`, `service`, `cost-center`, `managed-by`.
- Small modules; avoid over-abstraction.

## 7. Container & Kubernetes Design

- One container per process.
- Multi-stage Dockerfiles; non-root runtime user.
- Liveness/readiness/startup probes.
- Requests/limits for CPU/memory.
- ConfigMaps for non-secret config; Secrets/External Secrets for secrets.
- Namespaces per environment/domain concern.
- NetworkPolicies default-deny where practical.
- HPA for stateless services.
- StatefulSets only where required; prefer managed DBs in cloud.

## 8. Cost/Safety Controls

- Budget alarms in AWS.
- Small instance sizes for lab.
- Auto-shutdown/scale-down where possible.
- Prefer single NAT in lab (document HA trade-off).
- Avoid managed OpenSearch/MSK initially if cost is high; use self-managed on K8s for learning with explicit ADR.
- Cleanup checklist after every cloud session.

## 9. Infrastructure Risks

| Risk | Impact | Mitigation |
|---|---|---|
| Cloud cost overrun | Money waste | Budgets, small sizes, approval gates, cleanup |
| Over-complex local stack | Machine slowdown | Profiles, phased startup, resource limits |
| Network misconfiguration | Outage/security hole | Diagram + IaC + review + tests |
| Secret leakage | Security incident | No secrets in git, scanning, least privilege |
| Terraform state corruption | Infra drift/loss | Remote state, locking, backups |
