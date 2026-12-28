# Security Architecture

## Phase 7.1 decision

[ADR-0012](adr/0012-access-control.md) records why Identity signs access tokens with ES256 in the [target architecture](diagrams/phase-7-access-control.mmd). Follow [implementation progress](TODO.md#milestone-71--authentication--authorization) before relying on these controls.

## Baseline before Phase 7

Identity issues 15-minute HS256 access tokens with issuer, subject, issued-at and expiry. It checks the issuer for profile access and rotates refresh tokens. Gateway verifies a JWT on GET /v1/users/me and forwards the four authentication routes.

The following sections describe the target design. Explicit issuer and audience policy at Gateway, audience and role claims in Identity, and service-level role and ownership enforcement are Phase 7 work. See [milestone 7.1](TODO.md#milestone-71--authentication--authorization).

## 1. Security Goals

- Protect user identities, credentials, and synthetic PII.
- Prevent unauthorized access to APIs, services, data, and infrastructure.
- Ensure payment-like workflows are auditable and tamper-evident.
- Make security controls visible and testable, not implicit.

## 2. Trust Boundaries

1. **Public Internet -> Edge (CDN/WAF/LB):** untrusted.
1. **Edge -> API Gateway:** controlled ingress; only gateway exposed publicly.
1. **Gateway -> Internal Services:** private network; authenticated/authorized calls.
1. **Service -> Data Stores/Brokers:** private network; per-service credentials.
1. **CI/CD -> Cloud/K8s:** privileged; OIDC/least-privilege IAM.
1. **Admin/Ops access:** restricted, audited, MFA required (cloud accounts).

## 3. Identity and Access

### External authentication

- Identity Service issues JWT access tokens (short-lived) and refresh tokens (rotated).
- OAuth2/OIDC-style flows modeled; external IdP optional later.
- Gateway validates JWT signature/claims (iss, aud, exp, nbf, sub).

### Authorization

- **RBAC** for coarse roles: `guest`, `host`, `driver`, `admin`, `support`.
- **ABAC** for resource-level checks (e.g., booking owner, host owns listing, driver owns ride).
- Service-side authorization is mandatory even if gateway checks.

### Service-to-service auth

- Local/dev: network isolation + service tokens/mTLS optional.
- Kubernetes/cloud: mTLS via mesh or service identity + JWT/service accounts (phased).
- DB/broker credentials are per-service and least-privilege.

## 4. Data Protection

- **In transit:** TLS everywhere external; TLS/mTLS internal where feasible.
- **At rest:** disk/DB/storage encryption (RDS/S3/KMS in AWS; local equivalents documented).
- **Secrets:** never in git. Local dev uses env/secret files ignored by git; cloud uses Secrets Manager/SSM + KMS.
- **PII handling:** synthetic data only; redact emails/phones/tokens from logs.
- **Password storage:** Argon2id (preferred) or bcrypt with strong parameters.
- **Key management:** KMS for cloud keys; rotation policy documented.

## 5. Application Security Controls

| Risk | Control |
|---|---|
| Injection | Parameterized queries/ORM-safe APIs, input validation |
| Broken auth | Short-lived tokens, refresh rotation, logout/revocation strategy |
| Broken access control | Service-side RBAC/ABAC checks, ownership tests |
| SSRF | Allowlist outbound hosts, block metadata IPs where relevant |
| Mass assignment | Explicit DTO schemas |
| Rate abuse | Gateway rate limits, per-user/IP quotas |
| Replay/duplicate | Idempotency keys, nonce/event IDs |
| Vulnerable deps | Dependency scanning, pinned versions |
| Insecure deserialization | Typed schemas, no unsafe arbitrary object deserialization |
| Secrets leakage | Secret scanning, log redaction |
| Supply chain | Signed/verified images (later), SBOM, minimal base images |

OWASP API Security and ASVS concepts are used as review checklists.

## 6. External Integration Security (Port/Adapter)

- All third-party calls go through adapters with explicit timeouts, retries, and error mapping.
- Allowlist outbound hosts per adapter; block unexpected egress.
- Secrets/credentials for providers are injected into adapters only (never domain code).
- Validate and sanitize provider webhooks/callbacks at adapter boundary.
- Log provider call metadata safely (no secrets/PII); propagate correlation IDs.
- Circuit breakers prevent provider outages from cascading.

## 7. Infrastructure Security

- VPC with public/private subnet separation.
- Security groups: deny by default, allow specific ports/sources.
- NACLs as coarse stateless guardrails.
- No public DB/broker endpoints.
- IAM least privilege; no long-lived static keys for CI where OIDC possible.
- ECR image scanning; minimal base images; non-root containers.
- Kubernetes: RBAC, namespaces, NetworkPolicies, Pod Security standards, resource limits, read-only root FS where possible.
- Audit logging: CloudTrail/K8s audit logs/GitHub audit.

## 8. Security in Messaging and Events

- Broker auth/TLS (cloud/prod-like).
- ACLs per service (produce/consume only needed topics).
- Signed/validated event schemas (format-level validation; signatures optional later).
- No secrets/credentials in event payloads.
- Dedupe/event IDs prevent replay side effects.

## 9. Observability for Security

- Structured audit logs for auth, authorization failures, admin actions, payment state changes.
- Correlation IDs across request/event flows.
- Alerts for suspicious patterns: login failures, token abuse, unusual refund/cancel rates, DLQ growth.
- Immutable-ish log storage/retention in cloud.

## 10. Secure SDLC

- Threat model per major service/workflow.
- SAST/lint/type checks in CI.
- Dependency and container scans in CI.
- Secret scanning in CI.
- Code review for security-sensitive changes.
- Security tests: authZ tests, input validation, rate limit, token expiry/refresh, SSRF guard tests.

## 11. Compliance/Scope Note

This is a learning platform with simulated payments and synthetic data. It does **not** claim PCI DSS, SOC2, or GDPR compliance. We apply relevant controls as engineering practice and document gaps.
