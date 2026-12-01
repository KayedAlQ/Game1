# Codex review: M06 · Field encounters

Paste into Codex (game1 environment, branch claude/original-3d-action-rpg-v081uu). Send the answer to Claude.

```
You are reviewing milestone M06 of "The Echoes Beneath" (Godot 4.7.2, GDScript): enemies roam a
dungeon room; striking one first gives an advantage battle, being caught from behind an ambush;
after the battle the player returns to the same spot. Read docs/milestones/M06_field_encounters.md.

Review ONLY the M06 changes:
scripts/logic/encounter_rules.gd, scripts/logic/world_state.gd, scripts/logic/state_schema.gd and
scripts/logic/save_migrations.gd (save schema v2: "world"), scripts/autoload/scene_router.gd
(start_battle / take_pending_battle / finish_battle / take_return / fades), the M06 parts of
scripts/battle/battle_controller.gd (_from_field, banner, finish), scripts/main/game_over.gd + scene,
scripts/dungeon/field_enemy.gd + scenes/dungeon/field_enemy.tscn, scripts/dungeon/test_room.gd +
scenes/dungeon/test_room.tscn, the strike/invulnerability parts of scripts/player/humaid_controller.gd,
tools/setup_input.gd (strike), tests/logic/test_encounter_rules.gd, tests/logic/test_world_state.gd,
tests/autoload/test_scene_router_battle.gd, tests/dungeon/*.

Look for, in priority order:
1. Hand-off robustness: double engagement (two enemies touching at once, strike + contact same frame),
   the fade tween and scene change racing input, returning to the right scene, pending data leaking
   between battles, pause menu / save during a fade, what happens if the battle scene is opened
   without a pending battle, and saving/loading while a return is pending.
2. Encounter fairness: the rear-arc ambush rule vs camera-relative movement, strike hit-box size/
   timing vs contact radius (can the player strike reliably before contact?), invulnerability.
3. Enemy AI: sight cone + LOS correctness, chase/give-up thresholds, getting stuck on geometry,
   physics/performance with many enemies, RNG determinism for tests.
4. Save schema v2 + migration correctness; WorldState data shape.
5. Tests: important untested behaviour.

If Godot is available, run: godot --headless --path . --import && bash tools/check.sh.

Output: numbered findings with file:line, severity (high/medium/low), problem, concrete fix.
Say "no findings" for an empty category. Do not change files or open a pull request.
```
