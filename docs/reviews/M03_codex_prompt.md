# Codex review: M03 · Player controller & camera

Paste into Codex (game1 environment, branch claude/original-3d-action-rpg-v081uu). Send the answer to Claude.

```
You are reviewing milestone M03 of "The Echoes Beneath" (Godot 4.7.2, GDScript, Compatibility
renderer, target GTX 980 at 120 Hz). Read docs/milestones/M03_player_camera.md and
docs/MASTER_PLAN.md §5.2 for intent.

Review ONLY the M03 changes:
scripts/logic/locomotion.gd (+ tests/logic/test_locomotion.gd),
scripts/player/humaid_controller.gd + scenes/player/humaid.tscn,
scripts/player/camera_rig.gd + scenes/player/camera_rig.tscn,
scripts/components/interactable.gd + scenes/components/interactable.tscn,
scripts/main/courtyard_test.gd + scenes/main/courtyard_test.tscn,
scenes/main/boot.tscn + scripts/main/boot.gd, tools/setup_input.gd,
project.godot ([input], [layer_names], [physics] physics_interpolation),
tests/player/*.gd, tests/components/test_interactable.gd.

Look for, in priority order:
1. Movement feel and correctness: CharacterBody3D usage (floor snap, slopes, the custom
   _try_step_up assist: can it teleport through thin geometry, climb walls, jitter on stairs,
   fight move_and_slide?), gravity, edge cases (walking off ledges, ceilings, steep ramps).
2. Camera: SpringArm3D collision (clipping into walls at corners, near-plane clipping, the
   excluded target), follow smoothing with physics interpolation (stutter at 120 Hz?), mouse
   capture/release flow, gamepad right stick, zoom and recenter behaviour.
3. Input: tools/setup_input.gd action list for keyboard (physical keys) + Xbox pad; any
   conflicts (Esc on both pause and ui_cancel, run on RB vs future battle buttons).
4. Interaction: focus selection, prompt visibility, double-triggering, interacting while UI open.
5. Test quality: what important behaviour (real input paths, step-up edge cases) is untested?

If Godot is available, run: godot --headless --path . --import && bash tools/check.sh.

Output: numbered findings with file:line, severity (high/medium/low), problem, concrete fix.
Say "no findings" for an empty category. Do not change files or open a pull request.
```
