#!/usr/bin/env bash
# Checks the Godot version, then runs all headless tests. Exit code 0 = all passed.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
bash "$ROOT/tools/check-godot.sh"
cd "$ROOT"
"${GODOT:-godot}" --headless --path . --script res://tests/run.gd
