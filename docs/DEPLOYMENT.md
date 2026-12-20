# Deployment Architecture

## 1. Deployment Goals

- Repeatable, observable, reversible deployments.
- Independent service deployability.
- Same artifact promoted across environments where possible.
- No manual "snowflake" servers.

## 2. Environments & Promotion

| Stage | Purpose | Deployment Trigger | Data |
|---|---|---|---|
| Local | Dev/debug | manual | synthetic/local |
| CI | Build/test/scan | PR/push | ephemeral test data |
| Dev | Integration on shared env | merge/main (approved) | synthetic |
| Staging | Prod-like verification | promotion/manual approval | synthetic |
| Prod-like lab | operational learning | manual approval | synthetic |

Promotion rule: build once -> scan/test -> push artifact -> deploy same image digest.

## 3. CI/CD Pipeline (Target)

### CI (per service / changed paths)

1. Checkout + toolchain setup.
1. Format/lint/static analysis.
1. Type check.
1. Unit tests.
1. Integration/contract tests (as applicable).
1. Build artifact/image.
1. Dependency/container scan.
1. Push image to registry (on approved branch).
1. Publish SBOM/metadata (later phase).

### CD

- GitHub Actions builds images and updates manifests/tags.
- Argo CD reconciles desired state to cluster (GitOps).
- Devtron evaluated as UI/platform layer over Kubernetes workflows.

## 4. Deployment Strategies

| Strategy | Use Case | Risk | Rollback |
|---|---|---|---|
| Rolling | Default stateless services | moderate | redeploy previous version |
| Blue-green | risky releases, fast cutover | low runtime risk, higher cost | switch traffic back |
| Canary | high-risk or latency-sensitive changes | low | stop canary, route to stable |

All deployments must define health checks and rollback criteria.

## 5. Kubernetes Deployment Model

- Namespace per env (`symphony-dev`, `symphony-staging`, etc.).
- Deployment per stateless service.
- StatefulSet only when necessary.
- Service (ClusterIP) for internal access.
- Ingress/ALB for external access.
- ConfigMap/Secret/ExternalSecret for config.
- HPA for scale; PDB for availability.
- PodDisruptionBudget and resource requests/limits mandatory before prod-like.

## 6. Release Safety

- DB migrations run as controlled step (forward-compatible).
- Backward-compatible API/event changes first.
- Feature flags for risky behavior (simple config-based initially).
- Readiness gates prevent traffic to unhealthy pods.
- Graceful shutdown handles in-flight requests.

## 7. Rollback

- App rollback: previous image digest.
- Config rollback: Git revert.
- Schema rollback: compensating migration or restore (no unsafe automatic down migrations in prod-like).
- Event schema rollback: consumers must remain compatible.

## 8. Operational Runbooks (to be created)

- Deploy service.
- Roll back service.
- Scale service.
- Rotate secret.
- Apply DB migration.
- Handle failed deployment.
- Handle incident/sev triage.
