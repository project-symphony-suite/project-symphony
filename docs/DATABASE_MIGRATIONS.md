# Database Migration Standards

## Tooling and ownership

Project Symphony uses [dbmate](https://github.com/amacneil/dbmate) **v2.39.0** as its shared SQL migration runner. The tool is invoked by each service's Makefile; service runtimes do not take a dependency on the CLI. PostgreSQL schema files live under `db/migrations/` in the service repository. Each service owns one database, its migration history, its credentials, and its release ordering. Cross-service foreign keys and database reads are prohibited.

Install the pinned CLI with Go (or use an approved package source that provides the same release), then confirm `dbmate --version` reports `2.39.0`:

```sh
go install github.com/amacneil/dbmate/v2@v2.39.0
```

Use `IDENTITY_DATABASE_URL`, `BOOKING_DATABASE_URL`, and `PAYMENT_DATABASE_URL` for the respective service. The service Makefile maps its variable to dbmate's `DATABASE_URL`. Credentials must be supplied by the runtime environment or secret manager outside local development. Never commit `.env` or real credentials.

## File format and commands

Files use the format `YYYYMMDDHHMMSS_description.sql`, with a unique UTC timestamp prefix within the service repository. Each file has explicit `-- migrate:up` and `-- migrate:down` sections. The up section must be deterministic and safe to retry through the migration runner's tracking. Keep migrations small and focused. Never edit a migration after it has been applied anywhere; add a new migration to correct it.

Each PostgreSQL service exposes:

```sh
make migrate          # apply pending migrations; database must already exist
make migrate-status   # show applied and pending migrations
make migrate-new name=add_example
```

`make migrate` uses dbmate's `migrate` command, which does not create a database. A fresh local database is created by the platform Compose bootstrap first. `make migrate-new` creates an empty timestamped migration; fill in both sections before applying it. `dbmate rollback` is reserved for isolated local experiments and migration tests. Shared, staging, and production environments are forward-only; recover with a compatible corrective migration or the approved restore procedure.

## PostgreSQL conventions

- Use lowercase `snake_case` names and explicit constraint/index names.
- Store instants as `timestamptz`; use UUID identifiers unless a service contract documents another type. Store money as integer minor units with an explicit currency code, never floating point.
- Add `NOT NULL`, `CHECK`, `UNIQUE`, and same-database foreign-key constraints for domain invariants. Index foreign keys and demonstrated query paths; avoid speculative indexes.
- Keep credentials and sensitive values out of migration SQL. Passwords are one-way hashes produced by the application.
- Use transactions for related state changes. Do not encode cross-service invariants as database constraints.
- Apply expand/migrate/contract for changes that must coexist with rolling application versions. Add before use, backfill in bounded batches, switch readers/writers, and remove obsolete structures only in a later approved compatibility window.
- Review table rewrites and locking impact. Large backfills and concurrent index operations need an explicit operational plan.

## Verification and release

For each schema change, verify a fresh database bootstrap, an upgrade from the previous schema, constraints and indexes, and the service's relevant repository behavior. Run checks against the service's own database. Document the change purpose, compatibility, rollout, and recovery path in the migration or its pull request. A migration is complete only after the relevant checks and documentation are complete.

The platform repository owns the shared convention and local engine bootstrap. Service repositories own their migrations and commands. Compose's PostgreSQL engine may host multiple isolated databases for local resource efficiency; this does not change ownership boundaries.
