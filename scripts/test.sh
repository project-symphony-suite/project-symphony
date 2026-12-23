#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
uv run --locked pytest -q --cov=scripts --cov-branch --cov-report=term-missing --cov-report=json:.coverage.json
uv run --locked python scripts/check_coverage.py .coverage.json
