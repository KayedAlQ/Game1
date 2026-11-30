#!/usr/bin/env bash
# The gate every milestone must pass: import, unit tests, smoke, screenshots.
# Usage: bash tools/check.sh      (from the repo root; needs `godot` on PATH or $GODOT)
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
SCENES=(
  res://scenes/main/boot.tscn
  res://scenes/main/perf_baseline.tscn
)
LOG="$(mktemp)"
trap 'rm -f "$LOG"' EXIT

echo "== 1/4 import"
"$GODOT" --headless --path . --import >"$LOG" 2>&1 || { cat "$LOG"; echo "CHECK FAILED: import"; exit 1; }
if grep -E "^(ERROR|SCRIPT ERROR)" "$LOG"; then echo "CHECK FAILED: import errors"; exit 1; fi

echo "== 2/4 unit tests (GUT)"
if ! "$GODOT" --headless --path . -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json >"$LOG" 2>&1; then
  cat "$LOG"; echo "CHECK FAILED: tests"; exit 1
fi
grep -E "^(Tests|Passing Tests)" "$LOG" | sed 's/\x1b\[[0-9;]*m//g'

echo "== 3/4 smoke"
"$GODOT" --headless --path . -s tools/smoke.gd -- "${SCENES[@]}" >"$LOG" 2>&1 || { cat "$LOG"; echo "CHECK FAILED: smoke exit"; exit 1; }
if grep -E "^(ERROR|SCRIPT ERROR)" "$LOG"; then echo "CHECK FAILED: smoke errors"; exit 1; fi
grep "SMOKE DONE" "$LOG"

echo "== 4/4 screenshots"
if command -v xvfb-run >/dev/null 2>&1; then
  mkdir -p build/screens
  for s in "${SCENES[@]}"; do
    name="$(basename "$s" .tscn)"
    xvfb-run -a -s "-screen 0 1920x1080x24" "$GODOT" --rendering-driver opengl3 --resolution 1280x720 --path . \
      -s tools/screenshot.gd -- "$s" "build/screens/$name.png" 30 >"$LOG" 2>&1 || { cat "$LOG"; echo "CHECK FAILED: screenshot $name"; exit 1; }
    grep "SHOT" "$LOG"
  done
else
  echo "SKIP screenshots (no xvfb)"
fi

echo "CHECK OK"
