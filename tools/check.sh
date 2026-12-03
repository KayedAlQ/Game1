#!/usr/bin/env bash
# The gate every milestone must pass: import, unit tests, smoke, flow, screenshots + render checks.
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
  res://scenes/main/courtyard_test.tscn
  res://scenes/battle/battle.tscn
  res://scenes/dungeon/test_room.tscn
  res://scenes/main/game_over.tscn
  res://scenes/main/calendar_test.tscn
  res://scenes/dungeon/layer_1/section_a.tscn
  res://scenes/town/al_nadra.tscn
)
# Extra screenshots: "scene|name|prop=value prop=value"  (values must not contain spaces)
EXTRA_SHOTS=(
  "res://scenes/main/shader_lab.tscn|shader_lab_withered|withered=1.0 light_moving=false"
  "res://scenes/main/shader_lab.tscn|shader_lab_restored|withered=0.0 light_moving=false"
  "res://scenes/tests/outline_shadow_test.tscn|outline_shadow_on|outlines=true"
  "res://scenes/tests/outline_shadow_test.tscn|outline_shadow_off|outlines=false"
  "res://scenes/tests/lantern_fade_test.tscn|lantern_on|lantern=true"
  "res://scenes/tests/lantern_fade_test.tscn|lantern_off|lantern=false"
  "res://scenes/town/al_nadra.tscn|town_building|demo=true"
  "res://scenes/town/al_nadra.tscn|falaj_planner|falaj_demo=true"
  "res://scenes/town/al_nadra.tscn|blueprints|blueprint_demo=true"
  "res://scenes/town/al_nadra.tscn|quarter_board|board_demo=true"
  "res://scenes/town/al_nadra.tscn|quarter_people|board_demo=true board_page=2"
  "res://scenes/town/al_nadra.tscn|majlis|majlis_demo=1"
  "res://scenes/town/al_nadra.tscn|majlis_talk|majlis_demo=2"
)
# Render assertions on those shots: "mode|a|b|arg"  (see tools/image_compare.gd)
IMAGE_CHECKS=(
  "drained|shader_lab_restored|shader_lab_withered|0.08"
  "same_dark_area|outline_shadow_off|outline_shadow_on|0.005"
  "same_outside|lantern_off|lantern_on|0.42"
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
    IFS='|' read -r s name propstr <<<"$spec"
    read -r -a props <<<"$propstr"   # array: no globbing, no re-splitting
    out="build/screens/$name.png"
    rm -f "$out"
    xvfb-run -a -s "-screen 0 1920x1080x24" "$GODOT" --rendering-driver opengl3 --audio-driver Dummy --resolution 1280x720 --path . \
      -s tools/screenshot.gd -- "$s" "$out" 30 "${props[@]}" >"$LOG" 2>&1 || fail "screenshot $name exit"
    no_errors "screenshot $name errors"
    [[ -s "$out" ]] || fail "screenshot $name missing"
    echo "SHOT $out"
  done
  for chk in "${IMAGE_CHECKS[@]}"; do
    IFS='|' read -r mode a b arg <<<"$chk"
    "$GODOT" --headless --path . -s tools/image_compare.gd -- "$mode" "build/screens/$a.png" "build/screens/$b.png" "$arg" >"$LOG" 2>&1 || fail "render check $mode $a/$b"
    strip | grep IMGCHECK
  done
else
  echo "SKIP screenshots + render checks (no xvfb)"
fi

echo "CHECK OK"
