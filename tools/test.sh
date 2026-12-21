#!/usr/bin/env bash
# Checks the Godot version, then runs all headless tests. Exit code 0 = all passed.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
bash "$ROOT/tools/check-godot.sh"
cd "$ROOT"
# Generates what is not in the repo, such as translations.
"${GODOT:-godot}" --headless --import --path . > /dev/null 2>&1 || { echo "GODOT IMPORT FAILED" >&2; exit 1; }
"${GODOT:-godot}" --headless --path . --script res://tests/run.gd
