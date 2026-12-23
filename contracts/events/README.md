# Domain events v1

[The schema](domain-v1.schema.json) and [examples](examples/) define the wire contract. Run `make check` with uv 0.12.8 and Python 3.12 or later. Tests check the schema, each example, missing fields, malformed identifiers, incompatible versions and additive changes.

| Topic | Publisher | Events | Groups |
|---|---|---|---|
| ps.booking.v1 | booking-service | booking.created, booking.cancelled | ps.search.v1, ps.analytics.v1, ps.notification.v1 |
| ps.payment.v1 | payment-service | payment.authorized, payment.failed | ps.analytics.v1, ps.notification.v1 |

Use UTF-8 JSON. The Kafka key is the aggregate UUID, equal to the payload's booking or payment ID. The correlation ID is the booking UUID in both domains. Event IDs identify immutable facts across retries. Consumers tolerate new fields. Change the topic suffix and schema together for breaking changes. Keep credentials, contact details, raw requests and provider payloads out of the log.

Each topic has three partitions in local Compose with one replica. Domain records expire after seven days. Each group owns a separate dead-letter topic named by appending `.dlq` to the group name, with fourteen days of retention. The single local broker cannot tolerate disk loss. Partition keys preserve Kafka append order within a partition. Search also checks the booking revision to prevent late creation events overwriting cancellations.

Start Kafka and RabbitMQ with `docker compose --profile core up -d kafka rabbitmq`. Run `make topics` before workers start. The command checks existing settings and fails on drift. Inspect the topic before planning any change to partitions or retention. Increasing the partition count can change key placement.

Each group commits progress independently. A failed sink must either recover or confirm dead-letter publication before skipping a record. Monitor group lag with `docker compose exec kafka /opt/kafka/bin/kafka-consumer-groups.sh --bootstrap-server localhost:29092 --all-groups --describe`. Investigate a growing lag or dead-letter backlog before retention expires. Fix the cause, replay the original immutable event from the source partition with its original ID and key, and verify the target side effect before closing the incident. Avoid resetting a live group or blindly replaying an entire topic.
