#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=scripts/lib.sh
source "$(dirname "$0")/lib.sh"
cd "$ROOT"

require_cmd uv "install uv 0.12.8"
ruff check --select=ANN,TC .
uv run --locked mypy scripts tests
uv run --locked pyright
ok "Python type checks passed"
