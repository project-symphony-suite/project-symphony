# Local Development Environment

## Requirements

- Docker Desktop or Docker Engine with the Compose v2 plugin.
- At least 16 GB RAM and 40 GB free disk for selective use. The full profile is intended for machines with 32 GB RAM and 100 GB free disk.
- `make` and the repository's documented quality tools for `make check`.

## Start profiles

Copy `.env.example` to `.env` if you need custom local credentials or ports. The committed defaults are local-only placeholders; keep `.env` untracked.

```sh
make up-core       # PostgreSQL, Redis, Kafka + UI, RabbitMQ
make up            # core plus OTEL Collector, Prometheus, Grafana, Loki, Tempo
make up-full       # all profiles; adds OpenSearch, ClickHouse, MinIO
make ps
make infra-check
SYMPHONY_CHECK_OBSERVABILITY=1 make infra-check  # include telemetry health
make logs
make down          # stop containers, preserve named volumes
make clean         # same non-destructive stop operation
make infra-reset   # destructive: remove containers and all named data volumes
```

Services use named volumes and bind published ports to `127.0.0.1`. Do not publish these development endpoints to a network. OpenSearch security is disabled for this isolated local profile. Do not reuse its settings or placeholder credentials outside local development.

## Endpoints

| Component | URL / address | Local credentials |
|---|---|---|
| PostgreSQL admin | `localhost:5432` | `symphony` / `symphony_local_only`; bootstrap database `symphony` |
| Identity database | `localhost:5432/identity` | `identity` / `identity_local_only` |
| Booking database | `localhost:5432/booking` | `booking` / `booking_local_only` |
| Payment database | `localhost:5432/payment` | `payment` / `payment_local_only` |
| Redis | `localhost:6379` | none |
| Kafka | `localhost:9092` | none; UI `http://localhost:8080` |
| RabbitMQ | `amqp://symphony:symphony_local_only@localhost:5672` | UI `http://localhost:15672` (`symphony` / `symphony_local_only`) |
| OpenSearch | `http://localhost:9200` | none; Dashboards `http://localhost:5601` |
| ClickHouse | `http://localhost:8123` | `symphony` / `symphony_local_only`; native `localhost:19000` |
| MinIO | `http://localhost:9002` | `minioadmin` / `minioadmin_local_only`; console `http://localhost:9001` |
| Prometheus | `http://localhost:9090` | none |
| Grafana | `http://localhost:3000` | `admin` / `admin_local_only` |
| Loki | `http://localhost:3100` | none |
| Tempo | `http://localhost:3200` | none |
| OTLP | `localhost:4317` gRPC, `localhost:4318` HTTP | none |
| OTEL Collector health | `http://localhost:13133/` | none |

The OTEL Collector accepts OTLP traces, metrics, and logs and exports them to Tempo, Prometheus, and Loki. Grafana provisions all three data sources. Prometheus scrapes itself and the Collector's OTEL metrics endpoint; application services are added as they are implemented.

The MinIO container uses the pinned `ghcr.io/netvark/minio` community mirror because the previously configured Docker Hub image was no longer available. This image is for the local learning stack; review and approve the production image source separately.

## PostgreSQL databases

The first initialization creates `identity`, `booking`, `payment`, and `notification` databases, each owned by its matching local role. The `symphony` bootstrap role is an admin for initialization only. Override the service passwords in untracked `.env`. The init script only runs on an empty data volume; `make infra-reset` reinitializes it. This local setup mirrors the database-per-service ownership model; production still requires individually scoped credentials, network policy, and managed secret storage.

Service connection URLs are `IDENTITY_DATABASE_URL`, `BOOKING_DATABASE_URL`, `PAYMENT_DATABASE_URL`, and `NOTIFICATION_DATABASE_URL`; their local-only defaults are in `.env.example`. After the database engine is running and initialized, run `make migrate` from the relevant service repository. Migration commands and the pinned dbmate version are described in [DATABASE_MIGRATIONS.md](DATABASE_MIGRATIONS.md). The service migration command will not create a missing database.

## Troubleshooting and verification

### Phase 4 verification snapshot

- Docker Desktop 29.10.2 was started; the local Redis, OpenSearch, and ClickHouse containers reported healthy, and PostgreSQL accepted connections for migration checks.
- dbmate 2.39.0 applied Identity, Booking, and Payment migrations to their service databases and to newly created temporary databases. Each clean bootstrap reported one applied migration and zero pending migrations.
- Identity duplicate email and lowercase role inserts were rejected by unique and check constraints. Booking orphan property-unit and blank property inserts were rejected by foreign-key and check constraints. Payment orphan transaction and zero-amount intent inserts were rejected by foreign-key and check constraints.
- The temporary migration test databases were dropped after the checks; service databases and Compose volumes were preserved.
- API Gateway `npm run check` passed. Its Redis integration test verified that two gateway instances share an atomic rate-limit counter, return HTTP 429 at the limit, and allow requests again after TTL expiry.
- Search Service `make check` passed with local OpenSearch and Redis. Its strict `listings_v1` mapping, document upsert/query, 30-second cache, and invalidation after update were exercised.
- Analytics Service `make check` passed with local ClickHouse. The `domain_events_raw` table was created, a synthetic event was ingested twice, and `FINAL` report reads returned one event by ID.
- PostgreSQL logical dump/restore and OpenSearch export/replay restore checks passed on disposable databases/indexes with synthetic records. The records matched after restore and all drill targets were removed; see [DISASTER_RECOVERY.md](DISASTER_RECOVERY.md).
- Identity `make check` and `make test-integration` passed with PostgreSQL, including refresh rotation and revocation. Booking and Payment passed both commands with PostgreSQL and Redis, including concurrent idempotency, conflict, rollback and cache outage checks. Their packaged Java applications returned ready.
- Booking and Payment each applied both migrations to a fresh temporary database with zero pending migrations. The temporary databases were removed.
- Location and Matching passed their quality gates and live Redis tests, including presence expiry and atomic offer locks.

### Phase 2 verification snapshot (2026-12-20)

- All 14 containers in the core, full, and observability profiles reported healthy; HTTP readiness checks passed for Kafka UI, OpenSearch Dashboards, Grafana, and the OTEL Collector.

- A `docker stats --no-stream` sample showed about 2.9 GiB combined container memory use and about 34.9% combined CPU use (about 0.35 CPU cores at that instant). This point-in-time sample is not a capacity guarantee.

- `docker system df` reported 8.5 GB of images and 125 MB of named volumes. The stack has 14 images and 13 named volumes.

- Synthetic OTLP logs, metrics, and traces were queried successfully in Loki, Prometheus, and Tempo; Grafana's three data sources were confirmed.

- `make check` passed; an intentionally malformed YAML commit was rejected by the installed pre-commit hook.

- Docker daemon unavailable: start Docker Desktop / Docker Engine, then retry `make infra-check`.

- Port already allocated: override the matching variable in `.env` (for example `GRAFANA_PORT=3001`), then recreate the affected service.

- Health check is starting: wait for the configured start period, then inspect `make logs` and `make ps`.

- OpenSearch exits early on Linux: set `vm.max_map_count=262144` on the host as required by OpenSearch.

- Lost local state: `make infra-reset` deletes every Compose named volume, including databases and telemetry.

- Config-only validation works without a running daemon: `docker compose --profile core --profile full --profile observability config --quiet`.

`make infra-check` validates the Compose model, requires a running Docker daemon, and checks health for core services. Set `SYMPHONY_CHECK_FULL=1` or `SYMPHONY_CHECK_OBSERVABILITY=1` to include those profiles after starting them.

## Post-audit local verification

Payment applied migration `20261224020000` with five applied and zero pending. Both foreign keys validated against 155 currencies. Payment passed 31 tests. Search passed 68 tests and both synthetic listings were replayed with source-verified USD prices. The v2 cache refreshed and v1 was retained. The single-node OpenSearch primary was active with one unassigned replica.

For another environment follow the [Payment migration](https://github.com/project-symphony-suite/payment-service#currency-v1) and [Search reindex](https://github.com/project-symphony-suite/search-service#migrating-listing-prices) instructions. Run the service integration suites against disposable local dependencies. Do not infer a currency for existing documents.

## Phase 6 saga verification

Follow the [isolated saga drill](SAGA.md) for current Booking and Payment behavior. In Kafka mode, Payment now consumes booking creation and initiates authorization automatically. The manual intents below describe the earlier Phase 5 run.

## Phase 5 messaging verification

Use synthetic records only. Run `docker compose --profile core --profile full up -d --wait postgres redis kafka rabbitmq opensearch clickhouse` and then `make topics`. A fresh PostgreSQL volume creates the Notification role and database. For an existing volume, run `docker compose exec -T postgres sh /docker-entrypoint-initdb.d/10-init-databases.sh` after bringing the container up with its configured environment. This only creates missing roles and databases. Run `make migrate` in Booking, Payment and Notification. See the [event catalog](../contracts/events/README.md) for topic ownership and retention.

### Run the workers

Use separate shells in the indicated service repositories. Export `KAFKA_BOOTSTRAP_SERVERS=localhost:9092` in each. For the Java services, run `make build`, set the corresponding service database URL from the local environment example, and start each packaged JAR with Java 21. Use `HTTP_PORT=18101` for Booking and `HTTP_ADDR=:18102` for Payment. A second Payment instance on `:18103` with `SIMULATOR_APPROVE=false` exercises the decline path.

- Search uses `OPENSEARCH_URL=http://127.0.0.1:9200 uv run --locked python -m search_service.worker`.
- Analytics uses `CLICKHOUSE_URL=http://127.0.0.1:8123 CLICKHOUSE_PASSWORD=symphony_local_only uv run --locked python -m analytics_service.worker`.
- Notification uses `npm ci`, `npm run build` and `npm run worker` with local PostgreSQL and RabbitMQ defaults.

### Observed end-to-end drill

1. Seed a synthetic property, unit and one available night at 1250 USD minor units in Booking. Create a booking through `POST /v1/bookings` and repeat with the same idempotency key. Both responses returned the same booking ID. Poll OpenSearch `GET /booking_state_v1/_doc/{booking_id}` until revision 1 appears. An immediate read can return 404 while Kafka delivery is pending.
1. Send distinct synthetic intents for the same booking through `POST /v1/payments/intents` to the approving and declining simulators. Replaying each request with its original key reproduced HTTP 201 and 402 respectively. Cancel via `POST /v1/bookings/{id}/cancel`.
1. The two PostgreSQL outboxes contained four acknowledged events. Read the matching Kafka records by correlation ID without committing consumer offsets. Each key equaled the aggregate ID and all four records passed the JSON Schema. Search reached CANCELLED at revision 2. ClickHouse returned four events with `FINAL` filtered by the event IDs. Notification recorded four sent rows with one attempt each.
1. Stop the processes. Remove only the generated fixture rows and search document using their unique IDs. Kafka retains the synthetic events for seven days. Resetting consumer offsets after deleting fixture data can recreate those projections.

This drill exercises asynchronous fan-out. Booking confirmation and compensation after payment belong to the Phase 6 saga. A broker acknowledgement and a database commit are separate operations. If the relay crashes between them, the same event can arrive twice. Search compares revisions, Analytics reads immutable event IDs with FINAL, and Notification stores each ID once before queue dispatch.
