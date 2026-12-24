# Domain events v1

[The schema](domain-v1.schema.json) and [examples](examples/) define the wire contract. Run `make check` with uv 0.12.8 and Python 3.12 or later. Tests check the schema, each example, missing fields, malformed identifiers, incompatible versions and additive changes.

| Topic | Publisher | Events | Groups |
|---|---|---|---|
| ps.booking.v1 | booking-service | booking.created, booking.confirmed, booking.cancelled, booking.expired | ps.payment.v1.saga, ps.search.v1, ps.analytics.v1, ps.notification.v1 |
| ps.payment.v1 | payment-service | payment.authorized, payment.failed, payment.voided | ps.booking.v1.saga, ps.analytics.v1, ps.notification.v1 |

Use UTF-8 JSON. The Kafka key is the aggregate UUID, equal to the payload's booking or payment ID. The correlation ID is the booking UUID in both domains. Event IDs identify immutable facts across retries. Consumers tolerate new fields. Change the topic suffix and schema together for breaking changes. Keep credentials, contact details, raw requests and provider payloads out of the log.

Each topic has three partitions in local Compose with one replica. Domain records expire after seven days. Each group owns a separate dead-letter topic named by appending `.dlq` to the group name, with fourteen days of retention. The single local broker cannot tolerate disk loss. Partition keys preserve Kafka append order within a partition. Search also checks the booking revision to prevent late creation events overwriting cancellations.

Start Kafka and RabbitMQ with `docker compose --profile core up -d kafka rabbitmq`. Run `make topics` before workers start. The command checks existing settings and fails on drift. Inspect the topic before planning any change to partitions or retention. Increasing the partition count can change key placement.

Each group commits progress independently. A failed sink must either recover or confirm dead-letter publication before skipping a record. Monitor group lag with `docker compose exec kafka /opt/kafka/bin/kafka-consumer-groups.sh --bootstrap-server localhost:29092 --all-groups --describe`. Investigate a growing lag or dead-letter backlog before retention expires. Fix the cause, replay the original immutable event from the source partition with its original ID and key, and verify the target side effect before closing the incident. Avoid resetting a live group or blindly replaying an entire topic.

## Saga compatibility

Deploy Search, Analytics and Notification before enabling saga producers. Install service migrations first and provision both saga dead-letter topics with `make topics`. Upgrade Payment before Booking. Consumers read the existing v1 streams from their own group offsets.

- A new `booking.created` includes `payment_id`, `amount_minor`, `currency` and `expires_at` as a set. Payment uses this exact intent ID and amount. Never charge a historical creation without these fields. A partial instruction fails validation.
- Revision 1 means pending. Revision 2 confirms, cancels or expires a pending booking. Revision 3 cancels a confirmed booking. A historical cancellation at revision 2 can omit the payment ID. Saga producers include it on every transition.
- `payment.voided` has the authorization payload shape. It records reversal of an authorization. No capture or refund occurs. Booking compares the expected payment ID, customer, currency and amount before accepting an outcome.
- The event examples illustrate alternative outcomes independently. They do not represent a single ordered history. Keep the aggregate ID as the Kafka key and the booking ID as the correlation ID.

## Currency v1

[currency-v1.json](currency-v1.json) pins Booking's ISO 4217 List One snapshot (2026-09-17), limited to non-fund currencies with numeric minor units. Codes are exact uppercase ASCII. Amounts are integer minor units, so 100 represents USD 1.00, JPY 100 or KWD 0.100. The empty legacyBooking object means no payment fields. Never infer a currency for historical data.

Before rollout audit existing rows and replayable events. Quarantine unsupported values and reconcile with source records before replay. For additions, regenerate the schema and consumer snapshots, compare every code with Booking and Payment, deploy readers and database catalogs first, then enable writers. Preserve old codes for replay. Removing codes or changing units requires a new version and migration. Roll back producers before readers.
