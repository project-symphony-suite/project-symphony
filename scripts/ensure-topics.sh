#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
docker compose --profile core exec -T kafka bash -se <<'KAFKA'
set -euo pipefail
topics() {
  /opt/kafka/bin/kafka-topics.sh --bootstrap-server localhost:29092 "$@"
}
for topic in ps.booking.v1 ps.payment.v1 ps.notification.v1.dlq ps.analytics.v1.dlq ps.search.v1.dlq ps.booking.v1.saga.dlq ps.payment.v1.saga.dlq; do
  retention=604800000
  if [[ $topic == *.dlq ]]; then retention=1209600000; fi
  topics --create --if-not-exists --topic "$topic" --partitions 3 --replication-factor 1 \
    --config cleanup.policy=delete --config retention.ms="$retention"
  details=$(topics --describe --topic "$topic")
  echo "$details"
  if [[ $details != *PartitionCount:[[:space:]]3[[:space:]]* || $details != *ReplicationFactor:[[:space:]]1[[:space:]]* ||
        $details != *"retention.ms=$retention"* || $details != *"cleanup.policy=delete"* ]]; then
    echo "Unexpected local topic settings for $topic. Review before changing existing data." >&2
    exit 1
  fi
done
KAFKA
