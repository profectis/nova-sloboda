#!/usr/bin/env bash
# Fails if the Godot binary in $GODOT (or `godot` on PATH) is not the pinned version.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WANT="$(tr -d '[:space:]' < "$ROOT/.godot-version")"
BIN="${GODOT:-godot}"
HAVE="$("$BIN" --version 2>/dev/null | head -n1 || true)"
if [[ "$HAVE" == "$WANT"* ]]; then
  echo "Godot OK: $HAVE"
else
  echo "WRONG GODOT VERSION: need $WANT, found '${HAVE:-none}' ($BIN). Do not run or migrate the project until this is fixed." >&2
  exit 1
fi
