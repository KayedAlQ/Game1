#!/usr/bin/env bash
# The gate every milestone must pass: import, unit tests, smoke, flow, screenshots.
# Usage: bash tools/check.sh      (repo root; needs `godot` on PATH or $GODOT)
# Fails on: any non-zero exit, zero tests, tests != passing, any SCRIPT ERROR /
# Parse Error / ERROR line, wrong smoke scene count, missing/stale screenshots.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
SCENES=(
  res://scenes/main/boot.tscn
  res://scenes/main/perf_baseline.tscn
  res://scenes/main/shader_lab.tscn
)
# Extra screenshots: "scene|name|prop=value ..."
EXTRA_SHOTS=(
  "res://scenes/main/shader_lab.tscn|shader_lab_withered|withered=1.0 light_moving=false"
  "res://scenes/main/shader_lab.tscn|shader_lab_restored|withered=0.0 light_moving=false"
)
LOG="$(mktemp)"
trap 'rm -f "$LOG"' EXIT
ERR_RE='(^|[[:space:]])(SCRIPT ERROR|Parse Error|ERROR:)'

strip() { sed 's/\x1b\[[0-9;]*m//g' "$LOG"; }
fail() { strip | tail -40; echo "CHECK FAILED: $1"; exit 1; }
no_errors() { if strip | grep -E "$ERR_RE" >/dev/null; then strip | grep -E "$ERR_RE" | head -10; fail "$1"; fi; }

echo "== 1/5 import"
"$GODOT" --headless --path . --import >"$LOG" 2>&1 || fail "import exit"
no_errors "import errors"

echo "== 2/5 unit tests (GUT)"
"$GODOT" --headless --path . -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json >"$LOG" 2>&1 || fail "tests exit"
no_errors "script/parse errors during tests"
total="$(strip | sed -n 's/^Tests[[:space:]]\+\([0-9]\+\).*/\1/p' | tail -1)"
passing="$(strip | sed -n 's/^Passing Tests[[:space:]]\+\([0-9]\+\).*/\1/p' | tail -1)"
[[ -n "$total" && "$total" -gt 0 ]] || fail "no tests ran"
[[ "$total" == "$passing" ]] || fail "only $passing of $total tests passed"
echo "Tests $total, passing $passing"

echo "== 3/5 smoke"
"$GODOT" --headless --path . -s tools/smoke.gd -- "${SCENES[@]}" >"$LOG" 2>&1 || fail "smoke exit"
no_errors "smoke errors"
strip | grep -q "SMOKE DONE ${#SCENES[@]} scenes" || fail "smoke did not run all ${#SCENES[@]} scenes"
echo "SMOKE DONE ${#SCENES[@]} scenes"

echo "== 4/5 flow (main scene + navigation)"
"$GODOT" --headless --path . -s tools/smoke_flow.gd >"$LOG" 2>&1 || fail "flow exit"
no_errors "flow errors"
strip | grep -q "FLOW OK" || fail "flow incomplete"
echo "FLOW OK"

echo "== 5/5 screenshots"
if command -v xvfb-run >/dev/null 2>&1; then
  mkdir -p build/screens
  for s in "${SCENES[@]}"; do
    name="$(basename "$s" .tscn)"
    out="build/screens/$name.png"
    rm -f "$out"
    xvfb-run -a -s "-screen 0 1920x1080x24" "$GODOT" --rendering-driver opengl3 --audio-driver Dummy --resolution 1280x720 --path . \
      -s tools/screenshot.gd -- "$s" "$out" 30 >"$LOG" 2>&1 || fail "screenshot $name exit"
    no_errors "screenshot $name errors"
    [[ -s "$out" ]] || fail "screenshot $name missing"
    echo "SHOT $out"
  done
  for spec in "${EXTRA_SHOTS[@]}"; do
    IFS='|' read -r s name props <<<"$spec"
    out="build/screens/$name.png"
    rm -f "$out"
    # shellcheck disable=SC2086
    xvfb-run -a -s "-screen 0 1920x1080x24" "$GODOT" --rendering-driver opengl3 --audio-driver Dummy --resolution 1280x720 --path . \
      -s tools/screenshot.gd -- "$s" "$out" 30 $props >"$LOG" 2>&1 || fail "screenshot $name exit"
    no_errors "screenshot $name errors"
    [[ -s "$out" ]] || fail "screenshot $name missing"
    echo "SHOT $out"
  done
else
  echo "SKIP screenshots (no xvfb)"
fi

echo "CHECK OK"
