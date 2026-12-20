#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=scripts/lib.sh
source "$(dirname "$0")/lib.sh"
cd "$ROOT"

status=0
run_stage() {
  local name="$1"; shift
  info "=== $name ==="
  if "$@"; then
    ok "$name passed"
  else
    fail "$name failed"
    status=1
  fi
}

run_stage "fmt-check" ./scripts/fmt-check.sh
run_stage "lint" ./scripts/lint.sh
run_stage "typecheck" ./scripts/typecheck.sh
run_stage "test" ./scripts/test.sh
run_stage "build" ./scripts/build.sh
run_stage "scan" ./scripts/scan.sh

if [[ $status -ne 0 ]]; then
  fail "Quality checks failed. Fix all violations; do not bypass."
  exit 1
fi
ok "All quality checks passed."
