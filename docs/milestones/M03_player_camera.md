# M03 · Player controller & camera

**Phase:** Foundations · **Depends on:** M02 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
Humaid (a capsule placeholder) walks and runs around a grey-box courtyard with a third-person camera that never clips through walls, and can interact with objects.

## Task checklist
- [ ] `CharacterBody3D` controller: walk/run (Shift), smooth acceleration/turning, gravity, slopes, steps
- [ ] Input map: WASD + left stick, mouse/right-stick camera, E/A-button interact, Esc pause
- [ ] Camera rig: `SpringArm3D` with collision, orbit, zoom limits, soft follow, re-centre button
- [ ] `Interactable` component (`scripts/components/interactable.gd`): prompt label + `signal interacted(by)`
- [ ] Grey-box courtyard `scenes/main/courtyard_test.tscn` with walls, steps, a well primitive and 2 interactables
- [ ] Pure logic tests: movement-speed curve and input-to-direction mapping in `scripts/logic/locomotion.gd`
- [ ] Controller support check (Xbox layout)
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M03_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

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
