#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=scripts/lib.sh
source "$(dirname "$0")/lib.sh"
cd "$ROOT"

info "Build/validation (platform baseline)"
require_cmd bash
# Validate shell scripts parse
sh_files=$(git ls-files '*.sh' '.githooks/*' | tr '\n' ' ')
if [[ -n "${sh_files// }" ]]; then
  for f in $sh_files; do
    bash -n "$f"
  done
  ok "Shell scripts parse OK."
fi

# YAML lint also parses the tracked YAML files and is part of the documented toolchain.
yaml_files=$(git ls-files '*.yml' '*.yaml')
if [[ -n "$yaml_files" ]]; then
  require_cmd yamllint "install with: uv tool install yamllint"
  while IFS= read -r file; do
    [[ -z "$file" ]] || yamllint -c .yamllint.yml "$file"
  done <<< "$yaml_files"
  ok "YAML files parse OK."
fi

# Validate Makefile target list presence
grep -q "^check:" Makefile
ok "Build/validation passed"
