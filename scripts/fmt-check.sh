#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=scripts/lib.sh
source "$(dirname "$0")/lib.sh"
cd "$ROOT"

require_cmd ruff "install with: uv tool install ruff"
require_cmd mdformat "install with: uv tool install mdformat"

status=0
info "Checking Python formatting (ruff)"
if [[ -n "$(git ls-files '*.py')" ]]; then
  ruff format --check . || status=1
else
  ok "No Python files to format-check."
fi

info "Checking Markdown formatting (mdformat)"
md_files=$(git ls-files '*.md')
if [[ -n "$md_files" ]]; then
  git ls-files -z '*.md' | xargs -0 mdformat --check || status=1
else
  ok "No Markdown files."
fi

if [[ $status -ne 0 ]]; then
  fail "Formatting check failed. Run 'make fmt' for supported formatters and fix markdown manually if needed."
  exit 1
fi
ok "Formatting check passed"
