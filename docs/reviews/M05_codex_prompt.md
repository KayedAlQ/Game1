# Codex review: M05 · Battle core

Paste into Codex (game1 environment, branch claude/original-3d-action-rpg-v081uu). Send the answer to Claude.

```
You are reviewing milestone M05 of "The Echoes Beneath" (Godot 4.7.2, GDScript). Persona-style
turn-based battles. Read docs/milestones/M05_battle_core.md, docs/design/GDD.md §1 and
docs/MASTER_PLAN.md §5 for intent.

Review ONLY the M05 changes:
scripts/logic/battle/*.gd (BattleEngine, BattleUnit, BattleState, DamageCalc, DamageResult,
TurnQueue, BattleAI), scripts/data/*.gd (AbilityDef, CombatantDef, CharacterDef, EnemyDef,
EncounterDef, BattleBalance), data/**/*.tres + tools/make_battle_data.gd,
scripts/autoload/input_mode.gd (+ its use in humaid_controller.gd, camera_rig.gd, pause_menu.gd),
scripts/battle/battle_controller.gd + scenes/battle/battle.tscn, scenes/main/boot.*,
tests/logic/battle/*, tests/battle/*, tests/autoload/test_input_mode.gd.

Look for, in priority order:
1. Rules correctness: turn flow edge cases (actor KO'd mid-round, stun on the current actor,
   all enemies dying from a multi-target hit, round rollover, advantage/ambush), guard expiry,
   Grit regen timing, item counting (StringName vs String keys), heal caps, damage rounding,
   RNG determinism (any RNG use outside state.rng?).
2. Engine/UI contract: can the controller desync from the engine (input during animation,
   double-confirm, enemy turn racing the menu, retry while animating, scene freed mid-queue)?
3. Data: are all numbers in .tres/BattleBalance (nothing hard-coded in logic)? Resource sharing
   pitfalls (shared ability/enemy instances mutated at runtime?).
4. InputMode: unbalanced push/pop paths (scene changes, retry, freeing while paused/menu open).
5. Tests: important untested behaviour.

If Godot is available, run: godot --headless --path . --import && bash tools/check.sh.

Output: numbered findings with file:line, severity (high/medium/low), problem, concrete fix.
Say "no findings" for an empty category. Do not change files or open a pull request.
```
