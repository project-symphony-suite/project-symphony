#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=scripts/lib.sh
source "$(dirname "$0")/lib.sh"
cd "$ROOT"

status=0
info "Secret scan (gitleaks)"
require_cmd gitleaks "install from https://github.com/gitleaks/gitleaks/releases"
gitleaks detect --source . --config .gitleaks.toml --no-banner --redact || status=1

info "Dependency scan (platform baseline)"
require_cmd uv "install uv 0.12.8"
uv run --locked pip-audit || status=1

if [[ $status -ne 0 ]]; then
  fail "Scan failed."
  exit 1
fi
ok "Scan passed"
