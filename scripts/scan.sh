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
# Platform repo has no service dependencies yet. Service repos must run ecosystem-specific scanners.
ok "No service dependency manifests in platform repo yet. Per-service scans are mandatory in service repos."

if [[ $status -ne 0 ]]; then
  fail "Scan failed."
  exit 1
fi
ok "Scan passed"
