# Cost Model

## 1. Purpose

Estimate local resource requirements and high-level cloud costs. This is a learning estimate, not a billing quote. Actual AWS costs depend on region, usage, data transfer, and uptime.

## 2. Local Development Resource Requirements

### Minimum (lean, selective services)

- CPU: 4 cores (8 threads preferred)
- RAM: 16 GB
- Disk: 40 GB free SSD
- OS: Linux recommended

### Recommended (full local stack comfortable)

- CPU: 8 cores / 16 threads
- RAM: 32 GB (64 GB ideal for full stack + K8s + observability)
- Disk: 100+ GB free NVMe SSD

### Expected Local Components & Rough Footprint

| Component | CPU (idle/active rough) | RAM (rough) | Notes |
|---|---:|---:|---|
| PostgreSQL | low | 512MB-2GB | shared engine, multiple DBs |
| Redis | low | 128MB-512MB | small datasets |
| Kafka (KRaft) | medium | 1-2GB | JVM heap tuning needed |
| RabbitMQ | low | 256MB-512MB | |
| OpenSearch | medium/high | 2-4GB | memory hungry; biggest local cost |
| ClickHouse | medium | 1-2GB | |
| MinIO | low | 256MB-512MB | |
| Prometheus | low/medium | 512MB-1GB | depends on retention |
| Grafana | low | 256MB-512MB | |
| Loki | low/medium | 512MB-1GB | |
| Tempo/Jaeger | low/medium | 512MB-1GB | |
| OTEL Collector | low | 128MB-256MB | |
| 9 services (dev mode) | varies | 2-6GB total | depends on language/runtime |
| Local K8s (kind/minikube) | medium | 2-4GB overhead | on top of workloads |

**Practical guidance:** Do not run everything at once by default. Use Compose profiles/layered startup (data stores first, then core services, then observability).

## 3. Cloud Cost Principles

- No paid resources without explicit approval.
- Use smallest viable sizes for lab.
- Set AWS Budgets and alerts before provisioning.
- Prefer short-lived environments; destroy/stop when not in use.
- Tag all resources for cost allocation.
- Watch network egress and NAT costs.
- Managed services reduce ops burden but increase cost.

## 4. High-Level AWS Monthly Estimate (Lab, Low Traffic)

> Rough order-of-magnitude for a small learning environment in one region. Not a quote. Assumes modest uptime; 24/7 operation costs more.

| Resource | Lab Choice | Rough Monthly Range (USD) | Cost Driver |
|---|---|---:|---|
| EKS control plane | 1 cluster | $70-75 | fixed hourly |
| EC2 nodes (EKS) | 2-3 x t3.medium/t3.large | $60-220 | instance hours |
| RDS PostgreSQL | db.t4g.micro/small, single-AZ lab | $15-60 | instance + storage + backups |
| ElastiCache Redis | cache.t4g.micro/small | $12-40 | node hours |
| S3 | low GBs | $1-10 | storage/requests |
| ECR | few images | $1-5 | storage |
| ALB | 1 ALB | $20-30 + LCU | hourly + traffic |
| NAT Gateway | 1 (lab) | $35-50 + data | hourly + GB processed |
| CloudWatch | basic logs/metrics | $5-30 | ingestion/retention |
| Route53 hosted zone | 1 zone | $0.50-1 | fixed + queries |
| KMS/Secrets Manager | few secrets/keys | $1-5 | per secret/key/request |
| VPC endpoints (optional) | limited | $0-30 | hourly + data |
| MSK (Kafka managed) | smallest cluster | $150-400+ | expensive for lab |
| OpenSearch managed | small domain | $40-150+ | expensive for lab |

### Estimated Lab Profiles

| Profile | Composition | Rough Monthly (USD) |
|---|---|---:|
| Minimal cloud learning | VPC + EC2/EKS small + RDS + Redis + S3/ECR/ALB + 1 NAT | $250-500 |
| Full managed-ish | above + MSK + OpenSearch managed | $500-1000+ |
| Cost-optimized lab | EKS/EC2 small, single NAT, self-managed Kafka/OpenSearch/ClickHouse on K8s, stop when idle | $150-350 (with discipline) |

## 5. Cost Risks

| Risk | Why It Happens | Mitigation |
|---|---|---|
| NAT Gateway surprise | all private egress metered | single NAT in lab, VPC endpoints selectively, monitor |
| Managed Kafka/OpenSearch cost | fixed cluster pricing | self-manage in lab via K8s (with ops trade-off) |
| Idle resources | cluster left running | budget alerts, shutdown schedule, destroy non-needed env |
| Log/metric ingestion | high-cardinality/high volume | retention limits, sampling, filter noisy logs |
| Cross-AZ/data transfer | chatty services across AZs | keep traffic local, understand topology |
| EBS volumes left behind | orphaned after tests | cleanup checklist, tag-based audit |

## 6. Cost Controls / Checklist

Before provisioning:

- [ ] Estimate approved.
- [ ] Budget/alarm configured.
- [ ] Region chosen.
- [ ] Instance sizes minimal.
- [ ] Tags defined.
- [ ] TTL/owner noted.

After session:

- [ ] Destroy or stop non-needed resources.
- [ ] Check for orphaned EBS, EIPs, NAT, LBs, snapshots.
- [ ] Review Cost Explorer.

## 7. Cost Visibility

- AWS tags: `project=project-symphony`, `env`, `service`, `owner`.
- AWS Budgets: monthly limit + alert thresholds (50/80/100%).
- Cost Explorer review after each lab session.
- Document actual vs estimated in learning notes.
