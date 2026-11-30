# M01 · Project skeleton

> **For agentic workers:** REQUIRED SUB-SKILL: use superpowers:subagent-driven-development or
> superpowers:executing-plans to implement this task by task. Steps use `- [x]` checkboxes.

**Goal:** a Godot 4.7.2 project that boots to a placeholder title, has the agreed folder
layout and autoload stubs, runs automated tests headless, and has a performance baseline scene
Kayed can run on the GTX 980.

**Architecture:** Compatibility renderer. Rules live in `scripts/logic/` (pure `RefCounted`),
autoloads in `scripts/autoload/`. GUT runs tests from `res://tests`. `tools/check.sh` is the
single gate every later milestone must pass.

**Tech stack:** Godot 4.7.2-stable (GDScript, typed), GUT v9.7.1, bash, Xvfb + Mesa for screenshots.

**Spec:** `docs/MASTER_PLAN.md` §5–6; `docs/TOOLING.md`.

## Global constraints
- Godot **4.7.2-stable**; `rendering/renderer/rendering_method = "gl_compatibility"`.
- Typed GDScript everywhere; `snake_case` files; `PascalCase` `class_name`.
- No third-party addon except **GUT v9.7.1** in this milestone (pinned, vendored in `addons/gut/`).
- Window: 1920×1080 default, resizable, `canvas_items` stretch mode for UI.
- Performance target recorded, not enforced yet: 60 fps at 1080p on GTX 980.

## Review focus
1. **Fresh clone on Windows:** opening `project.godot` in Godot 4.7.2 imports cleanly with no errors (line endings, case-sensitive paths).
2. **Headless test run** exits non-zero when any test fails (so `check.sh` can actually gate).
3. **Missing Xvfb** (on the PC) must not break `check.sh`; the screenshot step is skipped with a warning.
4. **Autoload order:** `EventBus` loads before services that connect to it.
5. **Perf scene** works without a GPU vendor-specific feature (Compatibility only).

---

## Checklist

### Task 1: Godot project + folders + boot scene
**Files:**
- Create: `project.godot`, `icon.svg`, `scenes/main/boot.tscn`, `scripts/main/boot.gd`
- Create: `.gitkeep` in `assets/{models,textures,shaders,audio,fonts}`, `data/`, `scenes/{player,battle,dungeon,town,ui}`, `scripts/{logic,data,components}`, `tests/`
- Modify: `.gitignore` (already ignores `.godot/`)

- [x] Create `project.godot`: name "The Echoes Beneath", main scene `res://scenes/main/boot.tscn`, Compatibility renderer, 1920×1080, stretch `canvas_items`.
- [x] `boot.tscn`: a `Control` with a centred `Label` "The Echoes Beneath — dev build" and the version from `ProjectSettings.get_setting("application/config/version")` (set to `0.1.0`).
- [x] Verify: `godot --headless --path . --import` exits 0; `godot --headless --path . --quit-after 60` prints no `ERROR`.
- [x] Commit: `feat(M01): godot project skeleton and boot scene`

### Task 2: Vendor GUT and the test runner
**Files:**
- Create: `addons/gut/` (from tag `v9.7.1` of `https://github.com/bitwes/Gut`, only the `addons/gut` folder)
- Create: `.gutconfig.json` (`{"dirs":["res://tests"],"include_subdirs":true,"log_level":1,"should_exit":true}`)
- Create: `tests/test_sanity.gd`

- [x] Write `tests/test_sanity.gd`: `extends GutTest`, `func test_truth(): assert_eq(1 + 1, 2)`.
- [x] Enable the GUT plugin in `project.godot`.
- [x] Verify: `godot --headless --path . -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json` → `1 passed`, exit 0.
- [x] Add a temporary failing assert; verify exit code is non-zero; remove it.
- [x] Commit: `feat(M01): vendor GUT v9.7.1 and sanity test`

### Task 3: Autoload stubs
**Files:**
- Create: `scripts/autoload/event_bus.gd`, `game_state.gd`, `save_service.gd`, `scene_router.gd`
- Modify: `project.godot` (autoloads in this order: EventBus, GameState, SaveService, SceneRouter)
- Test: `tests/autoload/test_game_state.gd`, `tests/autoload/test_event_bus.gd`

**Interfaces (produced, used by M04+):**
- `EventBus`: `signal day_advanced(day: int)`, `signal slot_changed(slot: StringName)`, `signal battle_finished(result: Dictionary)`, `signal surge_hit(district_id: StringName)`, `signal flag_set(flag: StringName, value: Variant)`.
- `GameState`: `var data: Dictionary`; `func reset() -> void` (fills defaults); `func get_flag(flag: StringName, default: Variant = null) -> Variant`; `func set_flag(flag: StringName, value: Variant) -> void` (emits `EventBus.flag_set`).
- Default `data` keys: `{"schema_version": 1, "calendar": {"day": 1, "slot": "morning"}, "flags": {}, "party": [], "inventory": {}, "town": {}, "bonds": {}}`.
- `SaveService`, `SceneRouter`: empty stubs with a `func is_ready() -> bool: return true` (filled in M04 and M06).

- [x] Write tests: `test_reset_has_defaults` (asserts `GameState.data.schema_version == 1` and `calendar.day == 1`); `test_set_flag_emits` (watch `EventBus`, `set_flag(&"met_mahra", true)`, `assert_signal_emitted_with_parameters(EventBus, "flag_set", [&"met_mahra", true])`, `get_flag(&"met_mahra") == true`); `test_get_flag_default` (`get_flag(&"nope", 7) == 7`).
- [x] Run → FAIL. Implement. Run → PASS.
- [x] Commit: `feat(M01): autoload stubs (EventBus, GameState, SaveService, SceneRouter)`

### Task 4: Perf baseline scene + debug overlay
**Files:**
- Create: `scenes/main/perf_baseline.tscn`, `scripts/main/perf_baseline.gd`, `scenes/ui/debug_overlay.tscn`, `scripts/components/debug_overlay.gd`

- [x] `perf_baseline.tscn`: a ground plane, 1 shadowed `DirectionalLight3D`, a `Camera3D` slowly orbiting, and a grid of `MeshInstance3D` (low-poly spheres/boxes) totalling **≈150k triangles** in **≈400 draw calls** (the MASTER_PLAN budget).
- [x] Debug overlay (toggle **F3**, on by default in perf scene): FPS, frame time ms, draw calls (`RenderingServer.get_rendering_info(RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)`), primitives, video memory.
- [x] Boot scene gets a button "Perf baseline" → loads the perf scene; **Esc** returns to boot.
- [x] Verify headless boot of the perf scene prints no `ERROR`.
- [x] Commit: `feat(M01): perf baseline scene and F3 debug overlay`

### Task 5: `tools/check.sh` + screenshot step
**Files:**
- Create: `tools/check.sh`, `tools/screenshot.gd`, `tools/smoke.gd`

- [x] `check.sh` (bash, `set -euo pipefail`): (1) `--import`; (2) GUT run, fail on non-zero; (3) smoke: `tools/smoke.gd` loads each scene in a list (`boot`, `perf_baseline`), runs 30 frames, fails if any `ERROR` appears in output; (4) if `xvfb-run` exists, render `boot` and `perf_baseline` to `build/screens/*.png` via `tools/screenshot.gd`, else print `SKIP screenshots (no xvfb)`.
- [x] Verify: `bash tools/check.sh` → ends with `CHECK OK`; screenshots exist; Claude views them.
- [x] Commit: `feat(M01): tools/check.sh gate (tests, smoke, screenshots)`

### Task 6: Docs + review prompt
- [x] Update `docs/TOOLING.md` (GUT version, `check.sh` usage) and `docs/PROGRESS.md`.
- [x] Write `docs/reviews/M01_codex_prompt.md` (scope: the M01 diff; ask for Godot 4.7 API misuse, typed-GDScript issues, Windows path/line-ending risks, check.sh gating holes).
- [x] Commit + push.

---

## Build notes (2026-11-30)
- Autoload stubs were written just before their tests (tests confirm rather than drive them); TDD order is followed strictly from M02.
- Perf baseline finding: default 4-cascade shadows → 1,101 draw calls for 400 meshes; switched to 2 cascades / 60 m → 770. Rule added to MASTER_PLAN §5.1 (v1.1).
- **GTX 980 result (Kayed): 116 FPS / 8.6 ms, 763 draw calls, 312k primitives.** Budget confirmed with ~2× headroom.
- **Codex review done:** 9 findings, all valid; 8 fixed in M01, 1 deferred to M04. See `docs/reviews/M01_codex_review.md`. Gate re-verified by fault injection.

## Model / tool routing
| Task | Who |
|---|---|
| 1, 3, 5 | Opus (sets conventions everything else follows) |
| 2 | Haiku (vendoring) → Opus verifies |
| 4 | Sonnet |
| Review | Codex on Kayed's PC (prompt in `docs/reviews/`) |

## Acceptance criteria
- `bash tools/check.sh` prints `CHECK OK` in the cloud.
- Fresh clone opens in Godot 4.7.2 on Windows with no import errors.
- Boot scene shows the title and version; the "Perf baseline" button works; F3 toggles the overlay.
- Perf scene reports its triangle and draw-call counts.

## How Kayed tests this
1. `git pull` in your Game1 folder.
2. Open Godot 4.7.2 → **Import** → pick `Game1/project.godot` → **Import & Edit**. Wait for the import to finish; the Output panel should show no red errors.
3. Press **F5**. You should see "The Echoes Beneath — dev build 0.1.0".
4. Click **Perf baseline**. Let it orbit for 30 seconds and read the overlay (top-left). **Tell me the FPS and frame time.** This is our GTX 980 baseline.
5. Press **Esc** to go back, then close the game.
6. Run the Codex review: open Codex in the Game1 folder and paste `docs/reviews/M01_codex_prompt.md`.
