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

# Validate YAML parses
if [[ -n "$(git ls-files '*.yml' '*.yaml')" ]]; then
  require_cmd python3
  python3 - <<'PY'
import sys, yaml, pathlib, subprocess
files=subprocess.check_output(['git','ls-files','*.yml','*.yaml'], text=True).strip().splitlines()
for f in files:
    if not f: continue
    list(yaml.safe_load_all(pathlib.Path(f).read_text()))
print('YAML parse OK')
PY
fi

# Validate Makefile target list presence
grep -q "^check:" Makefile
ok "Build/validation passed"
