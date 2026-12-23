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
  git ls-files -z '*.sh' '.githooks/*' | xargs -0 shellcheck -x || status=1
else
  ok "No shell scripts to lint."
fi

info "Linting YAML files (yamllint)"
require_cmd yamllint "install with: uv tool install yamllint"
yaml_files=$(git ls-files '*.yml' '*.yaml')
if [[ -n "$yaml_files" ]]; then
  git ls-files -z '*.yml' '*.yaml' | xargs -0 yamllint -c .yamllint.yml || status=1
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
if git grep -nE '[[:blank:]]+$' -- '*.py' '*.sh' '*.yml' '*.yaml' '.githooks/*'; then
  fail "Trailing whitespace found."
  status=1
elif [[ $? != 1 ]]; then
  exit 1
fi

if git grep -nEi '#[[:space:]]*(noqa|type:[[:space:]]*ignore|pyright:|ruff:|shellcheck[[:space:]]+disable|pragma:[[:space:]]*no (cover|branch))' -- '*.py' '*.sh' '.githooks/*'; then
  fail "Inline quality suppressions require a reviewed policy change."
  status=1
elif [[ $? != 1 ]]; then
  exit 1
fi

if [[ $status -ne 0 ]]; then
  fail "Lint failed."
  exit 1
fi
ok "Lint passed"
