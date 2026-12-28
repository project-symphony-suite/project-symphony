# ADR-0012 — Authenticate callers and authorize each resource

**Accepted on 2026-12-28 for Phase 7.1.** The owner approved ES256 for access tokens. The route matrix below describes the implementation plan. Track delivery separately in [TODO](../TODO.md#milestone-71--authentication--authorization).

## Context

ADR-0006 requires service-side authorization. Today Gateway only proxies Identity. A successful profile request proves nothing about a caller's rights to a particular booking, payment or ride. Sharing one HS256 key across every verifier would let each service issue user tokens.

## Decision and rationale

Use ES256 for short-lived user access tokens. Only Identity holds the private key. Gateway and domain services can verify tokens independently using public keys. For example, a compromised Search verifier cannot use its public key to mint a driver token. A compromised service can still misuse data it can access, so every service must check its own resources.

RS256 would provide the same separation of duties and broad compatibility. We chose ES256 because the signature occupies 64 bytes instead of 256 for RSA-2048 and the existing Go and Node libraries passed a cross-language verification check. This saves 192 raw bytes on each token before encoding. We have no suite-wide throughput benchmark. Ed25519 remains an alternative if its support is verified across the stack. Keep opaque, rotating refresh tokens so Identity can invalidate sessions without a lookup on every access request.

## Target architecture

[Open the Mermaid source](../diagrams/phase-7-access-control.mmd). Solid lines show requests and local dependencies. Dotted lines show verification key distribution. Gateway currently proxies only Identity. The domain paths illustrate the target design. Payment creation remains internal. TLS and mTLS belong to 7.2.

## Token contract and rotation

Identity alone signs user tokens with ES256 (ECDSA P-256 and SHA-256). Distribute a trusted JSON Web Key Set (JWKS) containing only P-256 public keys. Start with a locally provisioned set. Validate key type and curve and reject duplicate key IDs. Pin the algorithm and select a configured key by kid. Reject unknown keys and never load URLs supplied by tokens. Require issuer identity-service, single audience symphony-api, canonical UUID subject, role, integer iat and exp, and a positive lifetime of at most 900 seconds. Reject future issue times, expired tokens and future nbf. Normalize the memory adapter's 16 random bytes to the same UUID text representation as PostgreSQL before issuance and lookup.

Registration always grants guest. Only an operator may provision a driver in trusted Identity storage. Login and refresh read the current role from that storage. Never trust roles in registration, headers or request bodies. No implicit admin access. Reject unknown roles. Existing HS256 tokens require refresh or login at coordinated cutover. Retain one-use refresh rotation and logout. Publish a replacement verification key before switching signers, then retire the old key after the last token expires. Remove compromised keys immediately. Role changes and logout can leave access valid for up to 15 minutes.

For internal HTTP operations, use independent high-entropy bearer credentials scoped to one caller and action, injected at runtime and compared in constant time. Never reuse a user token, forward a caller's credential to Location or enable a missing credential by default. Rotate both endpoints together. Transport protection is separate work under 7.2. Keep this lab private.

## Route inventory and proposed access matrix

Paths below are relative to /v1. The inventory covers registered business routes, not a promise of Gateway exposure. Use exact method and path matching, including on Java prefix contexts. Deny unlisted actions.

| Service | Method and path | Caller and authorization |
| --- | --- | --- |
| Gateway and Identity | POST /auth/register, /auth/login | Public entry, validate credentials on login |
| Gateway and Identity | POST /auth/refresh, /auth/logout | Require the refresh credential, preserve rotation and revocation |
| Gateway and Identity | GET /users/me | Guest or driver, load only the signed subject |
| Booking | GET /listings/{listingId}/availability | Public availability only |
| Booking | POST /bookings | Guest, derive userId from subject and reject mismatches |
| Booking | GET /bookings/{id}, POST /bookings/{id}/cancel | Guest, constrain lookup and cancellation to persisted owner |
| Payment | POST /payments/intents | Trusted booking workload only, derive customer and amount from trusted booking data |
| Payment | GET /payments/{id} | Guest, require persisted customer equal to subject |
| Matching | POST /rides/request | Guest, bind rider to subject before contacting Location |
| Matching | GET /rides/{id} | Owning guest or assigned driver with a live offer or accepted assignment |
| Matching | POST /rides/{id}/accept | Driver, verify subject, live offer and reservation atomically |
| Matching | POST /rides/{id}/cancel | Owning guest, check owner in the transition |
| Location | POST /location/update | Driver, bind driverId to subject |
| Location | GET /location/nearby | Matching workload only |
| Search | GET /search/listings | Public search |
| Search | PUT /listings/{listingId} | Catalog ingestion workload only |
| Notification | POST /notifications/send | Dispatch workload only |
| Analytics | POST /events | Event ingestion workload only |
| Analytics | GET /reports/events | Reporting workload only |

All services reserve GET /health, /ready and /metrics for internal probes and monitoring. Keep them out of public routing. Restrict Search and Analytics framework documentation and OpenAPI endpoints to local development. No WebSocket routes in scope.

## Denials and verification

Return 401 for missing or invalid credentials, 403 for a disallowed role or conflicting supplied owner, and 404 for absent or inaccessible records. Preserve 409 for conflicts after authorization. Scope idempotency and cached responses to the authorized principal. Never infer Payment ownership from a client request. Persist it in both adapters and reject reads when ownership is missing. In Matching, check ownership inside the same memory lock or Redis operation that changes the ride. A separate read could race reassignment.

1. Start with synthetic users A and B and driver D. Register, log in, call /users/me through Gateway and directly, refresh, retry the consumed refresh token and log out. Verify only the signed profile is returned.
1. Exercise absent, malformed, expired, future, wrong issuer, wrong audience, unsupported algorithm, unknown key and missing role credentials at both boundaries. Confirm rejected Gateway requests never reach Identity.
1. Create as A, read and cancel as B, then replay A's idempotency key as B. Verify no leaked response or changes to bookings, slots, payments, ledger, outbox, cache or locks. Repeat against memory and persistent adapters.
1. Attempt acceptance as a different driver and after offer expiry. Confirm D's valid reservation remains usable after a denied request. Try each workload credential on another route and reject user credentials on internal routes.
1. Check status codes, request IDs and sanitized logs. Exclude credentials, bodies and query strings. Record observed evidence and any unavailable telemetry before closure.

## Evidence and confidentiality

[ES256](https://www.rfc-editor.org/rfc/rfc7518.html#section-3.4) is standardized in RFC 7518. A disposable synthetic token signed by Identity’s Go library verified in Gateway’s fast-jwt library. This checks library compatibility only. Confirm Java and Rust verification with shared fixtures before deployment.

A signature authenticates the claims. Anyone holding a signed JWT can read them and replay it while valid. Omit names, email addresses and business data. Use [TLS for transport](https://www.rfc-editor.org/rfc/rfc7519.html#section-12) before network exposure. If even the subject and role must remain confidential to the client, opaque random identifiers with authenticated introspection avoid distributing decryption keys. Signed then encrypted JWTs would instead require recipient key management and nested validation.

## Alternatives and consequences

Gateway-only enforcement leaves direct calls unchecked. Shared HMAC is simpler locally but expands signing authority. Central token introspection enables faster revocation at the cost of a synchronous dependency. Local public-key validation requires coordinated key distribution and matching claim tests across languages. Static workload credentials need rotation and cannot identify individual processes. Revisit workload identity with transport security.
