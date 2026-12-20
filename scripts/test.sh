#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=scripts/lib.sh
source "$(dirname "$0")/lib.sh"
cd "$ROOT"

status=0
info "Running tests (platform baseline)"
if [[ -n "$(git ls-files '*.py')" ]]; then
  if command -v pytest >/dev/null 2>&1; then
    pytest -q || status=1
  else
    fail "pytest not found for Python tests."
    status=1
  fi
else
  ok "No test suites in platform repo yet (service repos/cross-service tests will add tests)."
fi
exit $status
