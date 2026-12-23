# Quality Standards (Local Enforcement Before CI/CD)

**Status:** Implemented and verified for the platform repo (Phase 2, Epic 2.1.2); the documented local toolchain is installed, `make check` passes, and the pre-commit hook blocks malformed YAML. Service-specific checks activate in each service's separate repository.\
**Purpose:** Enforce Project Symphony engineering standards locally with fast, deterministic, non-zero-failing checks. GitHub Actions reuse the same commands; CI is not the first quality gate.

## 1. Principles

- Local checks are mandatory; CI reuses them.
- Fail fast with clear output and non-zero exit codes.
- No silent skips. No suppressed compiler/linter/static-analysis errors to “make it pass”.
- No Git hook bypass (`--no-verify`) as a normal workflow.
- Run relevant checks after every AI-generated or modified code change.
- A task is not complete until relevant checks pass.
- Keep tooling minimal and fast enough for regular use.

## 2. Required Check Categories (per service)

| Category | Required | Notes |
|---|---|---|
| Formatting | Yes | Auto-fix locally; check mode in hooks/CI |
| Linting | Yes | Language idioms + bug-prone patterns |
| Static analysis | Yes | Language/compiler analyzers where available |
| Type checking | Yes | Strictest practical config; no `any`/untyped escapes |
| Unit tests | Yes | Fast, deterministic, no external dependencies |
| Integration tests | Yes (infrastructure required) | Use local containers/test fixtures; service-level scope |
| Build validation | Yes | Compile/package/build artifact |
| Dependency vulnerability scan | Yes | Local tool where practical; CI required |
| Secret scanning | Yes | Local tool where practical; CI required |

## 3. Planned Tooling by Language (pinned versions in implementation)

> Exact versions will be pinned in toolchain files during implementation (`.tool-versions`/`mise.toml`/`asdf`, lockfiles, Docker base images). The table below defines the baseline selection to evaluate/confirm.

| Language | Format | Lint | Static/Type | Unit/Integration Tests | Build | Notes |
|---|---|---|---|---|---|---|
| TypeScript / Node.js | Prettier | ESLint (strict, no-any rules) | `tsc --noEmit` (strict flags) | Vitest/Jest (final pick via ADR/note) + Supertest for HTTP | `tsc`/build script | Runtime validation at boundaries (zod/valibot) |
| Go | `gofmt` (and gofumpt optional) | `golangci-lint` | `go vet` + `go test` compile checks | `go test ./...` (+ `-race` where practical) | `go build ./...` | Explicit error handling enforced |
| Python | Ruff format | Ruff lint | Pyright or mypy (strict) | pytest (+ pytest-cov optional) | package/import/smoke build | Pydantic at boundaries |
| Java/Kotlin | Spotless/google-java-format or ktfmt (decision per JVM stack) | Checkstyle/Detekt | compiler + SpotBugs/Detekt/static checks | JUnit 5 (+ Testcontainers for integration) | Gradle/Maven build | Strong domain types, null safety |
| Rust | `cargo fmt` | `cargo clippy -- -D warnings` | Rust compiler + clippy | `cargo test` | `cargo build` | No `unwrap/expect` in prod paths |

## 4. Standard Per-Service Command Contract

Every service must expose the same command names (via Makefile/taskfile/package scripts/justfile — final choice documented during implementation):

| Command | Meaning | Must fail on violation |
|---|---|---|
| `make fmt` | Apply formatting | N/A |
| `make fmt-check` | Verify formatting | Yes |
| `make lint` | Run lint rules | Yes |
| `make typecheck` | Run strict type/static checks | Yes |
| `make test` | Run unit tests | Yes |
| `make test-integration` | Run integration tests (where applicable) | Yes |
| `make build` | Build/compile/package | Yes |
| `make scan` | Dependency/secret/security scan (local practical subset) | Yes |
| `make check` | Run all required local checks for service | Yes |

Services may add extra commands, but must not rename/remove the standard contract.

## 5. Repository-Level Commands

Root-level commands (planned):

| Command | Meaning |
|---|---|
| `make check` | Run checks for changed/affected services (default) |
| `make check-all` | Run checks for all services |
| `make check-<service>` | Run checks for one service |
| `make fmt-all` | Format all services |
| `make scan` | Run repo-level secret/dependency scans |
| `make hooks` | Install/configure Git hooks |

Affected-service detection should use git diff/path mapping to keep feedback fast.

## 6. Git Hooks

Hooks are required before first service implementation.

| Hook | Checks (fast subset) | Policy |
|---|---|---|
| `pre-commit` | format check, lint, type/static checks on affected files/services | non-zero blocks commit |
| `pre-push` (optional but preferred) | unit tests/build/scan subset for affected services | non-zero blocks push |

Rules:

- Hooks must be installable via a documented repo command.
- Hook scripts/config are versioned in repo.
- Bypassing hooks is not an accepted workflow.
- Hook runtime must stay reasonable; heavy suites move to pre-push/CI but remain mandatory in CI.

## 7. Dependency and Secret Scanning (Local Practical)

Planned baseline (finalized during implementation):

- **Secret scanning:** gitleaks (or equivalent) on staged changes/repo.
- **Dependency scanning:** OSV-scanner / npm audit / pip-audit / govulncheck / cargo-audit / OWASP dep checks as applicable per ecosystem.
- **Container scanning (when images exist):** Trivy/Grype in local/CI.

Scans must be documented with install steps and pinned versions.

## 8. Integration Test Infrastructure

- Provide local test dependencies via Docker Compose profiles (ephemeral ports/isolated DB/schema).
- Test naming convention separates unit vs integration (`*_test.go`, `*.spec.ts`, `tests/integration`, etc. per language).
- Integration tests must clean up or use isolated disposable resources.
- No integration test may hit real external providers; use simulators/mocks.
- External integrations must use port/adapter boundaries: domain tests use fakes; each adapter passes the same port contract tests; provider SDKs isolated to adapter packages/modules.

## 9. CI Compatibility (GitHub Actions)

- GitHub Actions workflows must call the same `make`/task commands.
- No separate “CI-only” quality policy.
- CI may add matrix/caching/parallelism, but pass/fail criteria remain identical.
- Required checks: fmt-check, lint, typecheck, test, build, scan (as configured), integration tests (where applicable).

## 10. Documentation Requirements

Every service README must include:

- prerequisites/toolchain version,
- setup/install,
- run locally,
- test commands (unit/integration),
- quality-check commands,
- common troubleshooting.

Root docs must include:

- this `docs/QUALITY_STANDARDS.md`,
- root command reference in `README.md`,
- TODO updates when enforcement is implemented.

## 11. Verification Procedure (Implementation Phase)

When Epic 2.1.2 is implemented, verify:

1. **Clean pass:** run `make check` on clean baseline — exits 0.
1. **Format failure:** introduce formatting violation — `fmt-check` exits non-zero.
1. **Lint failure:** introduce lint violation — exits non-zero.
1. **Type failure:** introduce type error/unsafe cast — exits non-zero.
1. **Test failure:** introduce failing unit test — exits non-zero.
1. **Hook enforcement:** attempt commit with violation — hook blocks.
1. **Scan check:** run secret/dependency scan command — exits 0 on clean baseline.
1. **CI parity:** confirm workflow commands map to local commands.

Record evidence in TODO/learning notes.

## 12. Exceptions

Exceptions are rare and temporary.

- Must be documented (scope, reason, owner, expiry/removal plan).
- Must not weaken safety-critical checks (typing, auth/security validation, tests for critical flows).
- Never use blanket disables (`skip`, global ignore) without narrow justification.

## 13. Current Status (Platform Repo Foundation)

- [x] Quality standards documented (this file).
- [x] Tool versions selected for the baseline: `ruff 0.17.8`, `mdformat 1.0.0`, `yamllint 1.38.0`, `shellcheck 0.12.0`, `gitleaks 8.30.1`. Availability is environment-specific; see the current execution note in `docs/TODO.md`.
- [x] Platform repo command contract implemented: `fmt`, `fmt-check`, `lint`, `typecheck`, `test`, `build`, `scan`, `check`, `check-all`, `hooks`.
- [x] Repo-level check runner implemented (`scripts/check.sh`) with non-zero failure.
- [x] Git hooks implemented in `.githooks/`; install with `make hooks`.
- [x] Secret scanning configured (`.gitleaks.toml` + `make scan`).
- [ ] Dependency scanning for service repos (activated when dependency manifests exist).
- [ ] Service command contracts implemented in each service repo.
- [x] CI workflows reusing local commands across all ten repositories (delivered before Phase 5).

## Required pull requests before Phase 5

The suite moves PR validation forward from Phase 12. Use feature branches in each affected repository. Direct pushes to the default branch are prohibited. Each PR must pass the GitHub Actions job `Required quality` against the current base before merge. Resolve review conversations and rerun checks after changes. Keep hooks enabled.

Import [the branch ruleset](../.github/required-quality.json) in each repository under Settings → Rulesets. Confirm active enforcement, default branch targeting, no bypass actors, no force pushes or deletion, required pull requests and strict status checks sourced from GitHub Actions. Verify the required job on the latest PR commit. A workflow file alone does not enforce merge policy.

The platform runs `make check` and validates all Compose profiles. Service gates include integration tests even when their local check target runs them separately. Use disposable dependencies. Review changes to workflow definitions and check commands as carefully as service code.

## Phase 6.1 runtime safety

Follow the [runtime safety matrix](RUNTIME_SAFETY.md) when adding handlers, dependencies and concurrent work. Reproduce each defect in a regression test, fix the cause and rerun the required job. Apply the exception policy above to any narrow suppression.
