# Codex review: M06 · Field encounters (incl. playtest changes 1–5 + respawn)

Paste into Codex (game1 environment, branch claude/original-3d-action-rpg-v081uu). Send the answer to Claude.

```
You are reviewing milestone M06 of "The Echoes Beneath" (Godot 4.7.2, GDScript): enemies roam a
dungeon room; striking one first gives an advantage battle, being caught from behind an ambush;
after the battle the player returns to the same spot. Five playtest rounds then added: an alert
("!") and slower chase, a strike lunge, HP/Grit carried between fights, D&D-style short/long rests
at safe spots, saving ONLY at safe spots, level gaps (outclassed enemies flee and are routed by a
first strike; red "!!" for much stronger ones), one action button, ally-target readability, and
enemy respawn on long rest. Read docs/milestones/M06_field_encounters.md (all "Playtest" sections)
and the 2026-12-01/02 rows of docs/design/DECISIONS.md.

Review ONLY the M06 changes:
- logic: scripts/logic/encounter_rules.gd, level_gap.gd, party_vitals.gd, progress.gd,
  world_state.gd, state_schema.gd, save_migrations.gd (save schema v2→v5: world, vitals, progress,
  delve), scripts/logic/battle/battle_engine.gd (start_vitals), scripts/data/enemy_def.gd (level),
  scripts/data/encounter_def.gd (level/total_xp)
- flow: scripts/autoload/scene_router.gd (start_battle / finish_battle / take_return / fades /
  resume_saved / TOWN_SCENE), the M06 parts of scripts/battle/battle_controller.gd (_from_field,
  carry_vitals, XP + vitals write-back, ally targeting prompt/camera/panel)
- field: scripts/dungeon/field_enemy.gd + scene (ALERT/CHASE/FLEE/GIVE_UP, threat, contact),
  scripts/dungeon/safe_spot.gd, scripts/ui/safe_spot_menu.gd, scripts/ui/pause_menu.gd (no Save),
  scripts/dungeon/test_room.gd + scene (rout, save/load hooks, PgUp/PgDn dev level keys),
  scripts/main/courtyard_test.gd (home safe spot, cross-scene load)
- player: scripts/player/humaid_controller.gd (do_action, strike lunge, is_striking, invulnerability,
  input_enabled cancelling the lunge), tools/setup_input.gd (interact = Space/E/LMB/A; strike retired),
  scripts/autoload/input_hints.gd
- tests: tests/logic/test_encounter_rules.gd, test_world_state.gd, test_party_vitals.gd,
  tests/autoload/test_scene_router_battle.gd, tests/dungeon/*, tests/player/test_humaid_strike.gd,
  tests/battle/test_battle_controller.gd + test_battle_menu_input.gd (new cases), tests/main/test_courtyard_back.gd

Look for, in priority order:
1. Hand-off robustness: double engagement (two enemies at once, strike + contact same frame, rout
   during a fade), fade/scene change racing input, returning to the right scene, pending data leaking
   between battles, resume_saved while a battle return is pending, loading from the pause menu in each
   scene, the safe-spot menu and pause menu both open, tree left paused.
2. Rules correctness: short rests (count, +50% rounding, cap), long rest (full, reset, day +1,
   respawn), KO → 1 HP, carried HP/Grit into battle and retry, XP only on victory, level-gap
   boundaries, rout vs advantage vs ambush, contact mid-swing.
3. Saving: only possible at safe spots; save schema v5 + every migration step v0→v5; validation of
   vitals/progress/delve; player position written by the right scene; anything that can corrupt or
   strand a save.
4. Enemy AI and player feel: sight cone + LOS, alert → chase/flee, flee getting stuck on walls, chase
   speed vs walk speed, lunge through walls/off ledges, step-up disabled during the lunge, the mouse
   click that only captures the cursor, performance with many enemies, RNG determinism for tests.
5. Tests: important untested behaviour.

If Godot is available, run: godot --headless --path . --import && bash tools/check.sh.

Output: numbered findings with file:line, severity (high/medium/low), problem, concrete fix.
Say "no findings" for an empty category. Do not change files or open a pull request.
```
