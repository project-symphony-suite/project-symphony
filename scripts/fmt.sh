#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=scripts/lib.sh
source "$(dirname "$0")/lib.sh"
cd "$ROOT"

require_cmd ruff "install with: uv tool install ruff"
# mdformat/yamllint have no fix mode for all cases; keep fmt focused and safe.
info "Formatting Python scripts (if any) with ruff format"
if [[ -n "$(git ls-files '*.py')" ]]; then
  ruff format .
else
  info "No Python files to format (platform baseline)."
fi
ok "fmt complete"
