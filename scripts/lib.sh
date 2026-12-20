#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export PATH="$HOME/.local/bin:$PATH"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
NC='\033[0m'

info() { printf '%b[INFO]%b %s\n' "$YELLOW" "$NC" "$*"; }
ok() { printf '%b[OK]%b %s\n' "$GREEN" "$NC" "$*"; }
fail() { printf '%b[FAIL]%b %s\n' "$RED" "$NC" "$*" >&2; }

require_cmd() {
  local cmd="$1"
  local hint="${2:-install $1}"
  if ! command -v "$cmd" >/dev/null 2>&1; then
    fail "Required command '$cmd' not found. $hint"
    return 1
  fi
}

collect_files() {
  git -C "$ROOT" ls-files -z --cached --others --exclude-standard
}

has_ext() {
  local ext="$1"
  git -C "$ROOT" ls-files --cached --others --exclude-standard | grep -E "\\.${ext}$" >/dev/null 2>&1
}
