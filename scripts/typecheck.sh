#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=scripts/lib.sh
source "$(dirname "$0")/lib.sh"
cd "$ROOT"

status=0
info "Type/static checks (platform baseline)"
if [[ -n "$(git ls-files '*.py')" ]]; then
  require_cmd ruff "install with: uv tool install ruff"
  ruff check --select=ANN,TC . || status=1
else
  ok "No Python files for type/static checks (service repos will enforce strict type checks per language)."
fi

# Shell scripts: shellcheck already covers static analysis in lint; keep explicit.
ok "Type/static check stage complete (service-level strict typecheck activates when services are added)."
exit $status
