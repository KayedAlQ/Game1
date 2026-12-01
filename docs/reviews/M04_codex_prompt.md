# Codex review: M04 · Game state & save/load

Paste into Codex (game1 environment, branch claude/original-3d-action-rpg-v081uu). Send the answer to Claude.

```
You are reviewing milestone M04 of "The Echoes Beneath" (Godot 4.7.2, GDScript; Windows is the
target platform). Read docs/milestones/M04_save_load.md (incl. "Carried over from the M01 Codex
review") and docs/MASTER_PLAN.md §5.3 for intent.

Review ONLY the M04 changes:
scripts/logic/state_schema.gd, scripts/logic/save_migrations.gd,
scripts/autoload/save_service.gd, scripts/autoload/game_state.gd, scripts/autoload/event_bus.gd,
scripts/ui/pause_menu.gd, scripts/main/courtyard_test.gd + scenes/main/courtyard_test.tscn,
tests/autoload/test_save_service.gd, tests/autoload/test_game_state.gd,
tests/logic/test_save_migrations.gd, tests/main/test_courtyard_save.gd, tests/main/test_courtyard_back.gd.

Look for, in priority order:
1. Data safety: can any sequence (crash mid-save, disk full, antivirus/OneDrive file locks on
   Windows, rename semantics on Windows when the target exists, a .tmp left behind) lose or
   corrupt BOTH the slot and its .bak? Is "load → migrate → normalise → validate → swap" truly
   all-or-nothing?
2. JSON fidelity: the int↔float normalisation (integral floats become ints), large numbers,
   NaN/INF, StringName keys, non-String dictionary keys, deep nesting, unicode.
3. Migration design: v0 detection by absence of "state", future migrations, refusing newer saves,
   forward compatibility of unknown keys.
4. Pause menu + courtyard hooks: tree pause interplay (input while paused, double toggles,
   physics interpolation after teleport on load), signal connections when scenes are freed,
   thumbnail capture.
5. Tests: important untested cases.

If Godot is available, run: godot --headless --path . --import && bash tools/check.sh.

Output: numbered findings with file:line, severity (high/medium/low), problem, concrete fix.
Say "no findings" for an empty category. Do not change files or open a pull request.
```
