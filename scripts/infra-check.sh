#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

if ! docker info >/dev/null 2>&1; then
  echo "Docker daemon is unavailable. Start Docker Desktop, then run: make infra-check" >&2
  exit 2
fi

services=(postgres redis kafka rabbitmq)
if [[ "${SYMPHONY_CHECK_FULL:-0}" == "1" ]]; then
  services+=(opensearch clickhouse minio)
fi
if [[ "${SYMPHONY_CHECK_OBSERVABILITY:-0}" == "1" ]]; then
  services+=(prometheus grafana loki tempo otel-collector)
fi

status=0
for service in "${services[@]}"; do
  state="$(docker compose ps --format '{{.Service}} {{.State}} {{.Health}}' "$service" 2>/dev/null || true)"
  if [[ "$state" != *"running healthy"* ]]; then
    echo "UNHEALTHY: ${state:-$service is not running}" >&2
    status=1
  else
    echo "HEALTHY: $service"
  fi
done
exit "$status"
