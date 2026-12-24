# Phase 7 handoff — Security Architecture

**Ready for planning. Implementation awaits explicit owner approval.** Follow the milestone gates in [the constitution](MASTER_CONSTITUTION.md). Start with 7.1 only after approval. Do not carry earlier merge permissions forward.

## Start here

The [platform and nine services](../README.md#repository-model-hybrid--adr-0009-a-004) are separate repositories. Keep local clones side by side. Read the [TODO](TODO.md#phase-7--security-architecture), [roadmap](ROADMAP.md), [security baseline](SECURITY.md), [ADR-0006](adr/0006-api-and-security-baseline.md), [quality standards](QUALITY_STANDARDS.md), [runtime safety guidance](RUNTIME_SAFETY.md) and affected service READMEs before changes. The TODO is the source of truth for progress.

Verify the GitHub account, remote and commit author. Fetch `origin/main` and inspect the working tree in each affected repository. Preserve local changes and untracked files. Create fresh branches from `origin/main`. Keep host ports 3030, 4000 and 9000 free in the local lab.

## Verified starting point

These observations describe the [local rollout](LOCAL_DEVELOPMENT.md#post-audit-local-verification). Recheck the environment before relying on them.

- Phases 6 and 6.1 merged. All 18 original audit issues closed. No production rollout. Use synthetic data only.
- Payment has five local migrations, 155 currency codes and validated foreign keys on intents and ledger entries. Search uses listings_v2 and the v2 Redis cache. Two synthetic records were replayed with source-verified USD amounts. The v1 index remains available. The local single-node OpenSearch replica is unassigned. Payment passed 31 tests and Search passed 68 during rollout.
- Identity issues 15-minute HS256 tokens with issuer, subject, issued-at and expiry. It verifies the issuer on profile requests. Refresh tokens rotate. Passwords use Argon2id. Gateway forwards registration, login, refresh and logout and verifies JWTs for GET /v1/users/me. Registration limits use Unicode code points.
- The security guide describes targets. Identity does not yet issue audience or role claims. Gateway's JWT registration supplies a secret without explicit issuer or audience policy. Domain authorization and role assignment need design and verification. The WebSocket ride diagram describes future work.

## First review after approval

1. Inventory actual endpoints in Gateway, Identity and domain services. Classify public, operational, service-only and user routes. Map each protected action to a trusted subject, role, resource owner and denial behavior. Include Booking, Payment and ride ownership. Treat request-supplied IDs as untrusted.
1. Propose the token contract and role source, including audience, issuer, expiry, algorithm, rotation and compatibility for existing tokens. Decide which checks belong at Gateway and which must run independently inside each service. Record decisions under the project ADR process.
1. Start with one protected request through Gateway and Identity. Test successful access, missing or expired tokens, incorrect issuer or audience, wrong roles, cross-user access and direct service calls. Verify denied writes leave domain data unchanged and logs omit credentials. Preserve refresh and logout behavior.
1. Record checks, failure demonstrations, residual risks and learning review in TODO. Obtain approval before advancing to 7.2 secrets and transport, 7.3 application and container controls, and 7.4 threat models. WebSocket delivery remains Phase 8.

Use local hooks and each repository's check and integration commands. Use async/await with try/catch in TypeScript. Keep both line and branch coverage strictly above 95% in Booking, Payment, Search, Notification and Analytics. Use concise PRs, never push to main or bypass Required quality. Verify checks against the exact head. Merge only with explicit authorization.
