# Service Quality Checklist (Hybrid Repo Model)

Use this checklist for every new service repo. Repo model is governed by ADR-0009; local enforcement baseline by `docs/QUALITY_STANDARDS.md`.

## Mandatory structure (each service repo)

- [ ] `README.md` with setup/run/test/quality commands.
- [ ] Source, tests, config, migrations (if applicable), Dockerfile, health endpoints.
- [ ] Pinned toolchain versions (`.tool-versions`/`mise.toml`/`asdf`/lockfiles as appropriate).
- [ ] Same command contract as platform repo: `fmt`, `fmt-check`, `lint`, `typecheck`, `test`, `test-integration`, `build`, `scan`, `check`.
- [ ] Git hooks installed via `make hooks` or equivalent; no `--no-verify` workflow.
- [ ] Strict typing/lint/static analysis enabled per language.
- [ ] Unit tests + integration test infrastructure.
- [ ] Dependency/secret scanning configured (local practical + CI mandatory).
- [ ] No vendor SDK imports in domain/application layers (ADR-0008).
- [ ] External integrations implemented as ports with swappable adapters.
- [ ] CI workflows reuse the exact local commands (no CI-only policy).

## Per-language minimum gates

| Service language | Format | Lint | Type/static | Tests | Build |
|---|---|---|---|---|---|
| TypeScript / Node.js | Prettier | ESLint (no any) | `tsc --noEmit` strict | Vitest/Jest + Supertest | build script |
| Go | gofmt/gofumpt | golangci-lint | go vet + compiler | `go test ./...` (+ race) | `go build ./...` |
| Python | Ruff format | Ruff | Pyright/mypy strict | pytest | package/import smoke |
| Java/Kotlin | Spotless or ktfmt | Checkstyle/Detekt | compiler + SpotBugs/Detekt | JUnit 5 + Testcontainers | Gradle/Maven |
| Rust | cargo fmt | clippy -D warnings | compiler/clippy | cargo test | cargo build |

## Verification before task completion

1. `make check` passes on clean tree.
1. Intentional violations fail non-zero for format/lint/typecheck/test/build/scan (at least once per new service).
1. Hook blocks a bad commit.
1. Commands documented in service README.
1. AI agent ran checks after generating/modifying code.
