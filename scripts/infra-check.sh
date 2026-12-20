#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

if ! docker info >/dev/null 2>&1; then
  echo "Docker daemon is unavailable. Start Docker Desktop, then run: make infra-check" >&2
  exit 2
fi

services=(postgres redis kafka kafka-ui rabbitmq)
if [[ "${SYMPHONY_CHECK_FULL:-0}" == "1" ]]; then
  services+=(opensearch opensearch-dashboards clickhouse minio)
fi
if [[ "${SYMPHONY_CHECK_OBSERVABILITY:-0}" == "1" ]]; then
  services+=(prometheus grafana loki tempo otel-collector)
fi

http_endpoint() {
  case "$1" in
    kafka-ui) printf '8080 /\n' ;;
    opensearch-dashboards) printf '5601 /\n' ;;
    grafana) printf '3000 /api/health\n' ;;
    otel-collector) printf '13133 /\n' ;;
    *) return 1 ;;
  esac
}

status=0
for service in "${services[@]}"; do
  container_id="$(docker compose ps -q "$service" 2>/dev/null || true)"
  if [[ -z "$container_id" ]]; then
    echo "UNHEALTHY: $service is not running" >&2
    status=1
    continue
  fi

  container_status="$(docker inspect --format '{{.State.Status}}|{{if .State.Health}}{{.State.Health.Status}}{{else}}none{{end}}' "$container_id")"
  state="${container_status%%|*}"
  health="${container_status#*|}"
  if [[ "$state" != "running" ]]; then
    echo "UNHEALTHY: $service state=$state" >&2
    status=1
    continue
  fi

  if [[ "$health" == "healthy" ]]; then
    echo "HEALTHY: $service"
    continue
  fi

  if [[ "$health" != "none" ]]; then
    echo "UNHEALTHY: $service health=$health" >&2
    status=1
    continue
  fi

  if endpoint="$(http_endpoint "$service")"; then
    read -r container_port path <<< "$endpoint"
    host_port="$(docker compose port "$service" "$container_port" | awk -F: '{print $NF}')"
    if curl --fail --silent --show-error --max-time 5 "http://127.0.0.1:${host_port}${path}" >/dev/null; then
      echo "HEALTHY: $service (HTTP ${path})"
    else
      echo "UNHEALTHY: $service HTTP endpoint ${path} failed" >&2
      status=1
    fi
  else
    echo "UNHEALTHY: $service has no health check" >&2
    status=1
  fi
done
exit "$status"
