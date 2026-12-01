# M03 · Player controller & camera

**Phase:** Foundations · **Depends on:** M02 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
Humaid (a capsule placeholder) walks and runs around a grey-box courtyard with a third-person camera that never clips through walls, and can interact with objects.

## Task checklist
- [x] `CharacterBody3D` controller: walk/run (Shift), smooth acceleration/turning, gravity, slopes, steps
- [x] Input map: WASD + left stick, mouse/right-stick camera, E/A-button interact, Esc pause
- [x] Camera rig: `SpringArm3D` with collision, orbit, zoom limits, soft follow, re-centre button
- [x] `Interactable` component (`scripts/components/interactable.gd`): prompt label + `signal interacted(by)`
- [x] Grey-box courtyard `scenes/main/courtyard_test.tscn` with walls, steps, a well primitive and 2 interactables
- [x] Pure logic tests: movement-speed curve and input-to-direction mapping in `scripts/logic/locomotion.gd`
- [ ] Controller support check (Xbox layout)
- [x] `tools/check.sh` green; screenshots checked
- [x] Codex review prompt written; review run; 10 findings verified & fixed (`docs/reviews/M03_codex_review.md`) (`docs/reviews/M03_codex_prompt.md`), review run, findings checked
- [x] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Build notes (2026-12-01)
- Opus: `Locomotion` (11 tests) + input map (`tools/setup_input.gd`, physical keys + Xbox pad).
- Sonnet subagent: Humaid controller, camera rig, Interactable, courtyard, 16 tests. Reviewed by Opus
  (gate re-run independently, screenshot checked, code read).
- Deviations accepted: step-up assist (`_try_step_up`, ≤0.3 m) since the capsule can't slide up 0.2 m
  risers; `set_move_input(v, run)` test hook; camera releases the mouse on Esc before Esc means "back".
- Opus fix: **physics interpolation on** + camera follows `get_global_transform_interpolated()`
  (body moves at 60 Hz, Kayed's monitor renders at 120 Hz → would stutter).
- **Kayed playtest (2026-12-01):** camera rotation too fast → mouse 0.003→0.0018 rad/px, stick 2.5→1.6 rad/s,
  plus a `look_sensitivity` multiplier (settings menu in M25). Stairs "tough the first time" → **reproduced**:
  2 of 8 approaches (walk straight / run at 45°) stuck. Cause: step-up judged the step by the capsule's
  contact with the step EDGE (diagonal normal) and looked ahead along the movement direction (short of the
  edge on diagonals). Fix: ray cast down **into** the step (opposite the wall's horizontal normal) to find the
  flat top; only ceilings rejected by the contact normal. Regression test `test_humaid_stairs` (8 approaches,
  walk + run, 0–45°): fails before, passes after, 3/3 repeat runs.
- **Re-test (Kayed): fixed, all good.**
- Controller support: mapped (Xbox layout) but **not yet tested on a real pad** (Kayed's playtest).

## Files touched
- `scenes/player/humaid.tscn`
- `scripts/player/humaid_controller.gd`
- `scripts/logic/locomotion.gd`
- `scenes/player/camera_rig.tscn`
- `scripts/components/interactable.gd`
- `scenes/main/courtyard_test.tscn`
- `tests/logic/test_locomotion.gd`
- `project.godot (input map)`

## Model / tool routing
| Who | Does |
|---|---|
| Sonnet | controller + camera |
| Opus | feel tuning + review |
| Codex (Kayed's PC) | milestone review |

## Acceptance criteria
- Moves smoothly with keyboard/mouse and gamepad
- Camera never ends up inside walls
- Interact prompt appears near objects and fires
- 60 fps in the courtyard on the PC
- `check.sh` green

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. **F5** → **Courtyard test**.
2. Walk, run, circle the well, push the camera into walls.
3. Press **E** at the glowing objects.
4. Tell me how movement *feels* (too floaty? too slow?) and whether the camera ever annoys you. Try a controller if you have one.
