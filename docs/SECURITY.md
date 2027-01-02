# Security Architecture

## Phase 7.1 decision

[ADR-0012](adr/0012-access-control.md) records why Identity signs access tokens with ES256 in the [target architecture](diagrams/phase-7-access-control.mmd). Follow [implementation progress](TODO.md#milestone-71--authentication--authorization) before relying on these controls.

## Phase 7.1 rollout for the private lab

Roll out the [route matrix](adr/0012-access-control.md) in dependency order. The following settings apply to the Phase 7.1 service branches. Keep access on the private lab network until transport protection is verified.

1. Configure Identity with a P-256 private PEM in `JWT_PRIVATE_KEY` and a unique `JWT_KEY_ID`. Distribute only the corresponding public verification set in `JWT_JWKS` to Gateway, Booking, Payment, Matching and Location. Provision driver UUIDs in Identity's `DRIVER_USER_IDS`. Restart to reload configuration.
1. Give Matching and Location the same dedicated `LOCATION_LOOKUP_TOKEN`. Give only the relevant caller and receiver a distinct random 43–128 character base64url credential for each remaining internal operation. Payment uses `PAYMENT_INTENT_TOKEN`, Search uses `CATALOG_WRITE_TOKEN`, Notification uses `NOTIFICATION_DISPATCH_TOKEN` and Analytics uses separate `EVENT_INGEST_TOKEN` and `REPORT_READ_TOKEN`. Send credentials as bearer tokens. Do not route these operations through Gateway.
1. Start the destination services first. Test direct calls with missing credentials, the wrong role and an unrelated account. After confirming service-side checks, set `BOOKING_SERVICE_URL`, `PAYMENT_SERVICE_URL`, `LOCATION_SERVICE_URL` and `MATCHING_SERVICE_URL` on Gateway to trusted origins. Unset an origin to disable its routes during rollback.
1. For planned rotation, publish both public keys first. Change Identity's active signer and provide `JWT_PREVIOUS_KEY_ID` and `JWT_PREVIOUS_PUBLIC_KEY` for the retiring public key. After 15 minutes from the last old issuance, remove the previous settings and old JWKS entry, then reload. Revoke compromised keys immediately. User sessions still carrying HS256 access tokens need refresh or login.
1. Run the [authenticated saga drill](SAGA.md) after building both JVM services. Check that booking confirmations debit inventory once, cancellation and failure restore it, and late approvals are voided. Review request IDs and statuses without printing headers or bodies.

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
