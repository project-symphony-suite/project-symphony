#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=scripts/lib.sh
source "$(dirname "$0")/lib.sh"
cd "$ROOT"

status=0

info "Linting shell scripts (shellcheck)"
require_cmd shellcheck "install from https://github.com/koalaman/shellcheck/releases"
sh_files=$(git ls-files '*.sh' '.githooks/*' | tr '\n' ' ')
if [[ -n "${sh_files// }" ]]; then
  # shellcheck disable=SC2086
  shellcheck -x $sh_files || status=1
else
  ok "No shell scripts to lint."
fi

info "Linting YAML files (yamllint)"
require_cmd yamllint "install with: uv tool install yamllint"
yaml_files=$(git ls-files '*.yml' '*.yaml')
if [[ -n "$yaml_files" ]]; then
  # shellcheck disable=SC2086
  yamllint -c .yamllint.yml $yaml_files || status=1
else
  ok "No YAML files to lint (baseline)."
fi

info "Linting Python files (ruff)"
require_cmd ruff "install with: uv tool install ruff"
if [[ -n "$(git ls-files '*.py')" ]]; then
  ruff check . || status=1
else
  ok "No Python files to lint (baseline)."
fi

info "Basic repo hygiene checks"
# no merge conflict markers
if git ls-files -z | xargs -0 grep -lE '^(<<<<<<<|=======|>>>>>>>)' 2>/dev/null; then
  fail "Merge conflict markers found."
  status=1
fi
# no trailing whitespace in tracked text files (except markdown where allowed by editorconfig? we still check but md trim is false; skip md)
tw_files=$(git ls-files | grep -vE '\.md$' | while read -r f; do [[ -f "$f" ]] && grep -lP '[ \t]+$' "$f" 2>/dev/null && echo "$f"; done || true)
if [[ -n "$tw_files" ]]; then
  fail "Trailing whitespace found in:"
  echo "$tw_files" >&2
  status=1
fi

if [[ $status -ne 0 ]]; then
  fail "Lint failed."
  exit 1
fi
ok "Lint passed"
