# Codex review: M07 · Calendar & day slots

Paste into Codex (game1 environment, branch claude/original-3d-action-rpg-v081uu). Send the answer to Claude.

```
You are reviewing milestone M07 of "The Echoes Beneath" (Godot 4.7.2, GDScript): time now exists.
Days have Morning/Afternoon/Evening/Night slots (day 1 = 1 September), chapters have a full-moon
deadline (chapter 1: day 45), missing it is game over with a rewind to the weekly autosave, summer
afternoons block outdoor work, a calendar HUD shows date/slot/week/moon, and the dungeon's
"go back to town" now ends the day's trip at evening (sleep = next morning). Read
docs/milestones/M07_calendar.md (Design section) and the 2026-12-02 rows of docs/design/DECISIONS.md.

Review ONLY the M07 changes:
- logic: scripts/logic/calendar_rules.gd, scripts/data/chapter_def.gd, data/chapters/chapter_1.tres,
  scripts/logic/state_schema.gd + scripts/logic/save_migrations.gd (save schema v6: calendar.chapter),
  scripts/logic/party_vitals.gd (long_rest no longer moves time)
- service: scripts/autoload/calendar.gd (new autoload, registered in project.godot after SceneRouter)
- scenes/UI: scripts/ui/calendar_hud.gd (+ MoonIcon), scripts/main/calendar_test.gd +
  scenes/main/calendar_test.tscn, scripts/main/game_over.gd + scenes/main/game_over.tscn (reason
  text, rewind), scripts/main/boot.gd + scenes/main/boot.tscn (Calendar test button),
  scripts/main/courtyard_test.gd (Go down the Well, take_return on ready, HUD, ensure_rewind_point),
  scripts/dungeon/test_room.gd (HUD, ensure_rewind_point), scripts/ui/safe_spot_menu.gd (sleep /
  return_from_dungeon), scripts/battle/battle_controller.gd (defeat reason), tools/check.sh
- tests: tests/logic/test_calendar_rules.gd, tests/autoload/test_calendar.gd,
  tests/main/test_calendar_scenes.gd, and the changed cases in tests/logic/test_party_vitals.gd and
  tests/dungeon/test_test_room.gd

Look for, in priority order:
1. Deadline + rewind correctness: off-by-one on the moon night, skip_days past the moon, a missed
   moon during a scene transition or while a menu holds the pause, rewind when the autosave is
   missing/damaged/from another chapter, the rewind point being overwritten by a bad moment (e.g. an
   autosave written after the moon was already missed, or mid-handoff), game over reason leaking.
2. Time rules: slot rollover, spend() refusing without cost, return_from_dungeon never moving time
   backwards, summer detection, sleeping from any slot, signals emitted once and in order.
3. Saving: autosave contents (player scene/position written by the right scene), schema v6
   migration from every older version, validation of slot/chapter (chapter id becomes a file path),
   interaction with "saving only at safe spots" and the M06 SceneRouter rules (one transition,
   tokens, resume fallback).
4. HUD/UI: refresh on every change (including loads and debug jumps), moon drawing for all phases,
   readability, the calendar test's debug buttons breaking invariants.
5. Tests: important untested behaviour.

If Godot is available, run: godot --headless --path . --import && bash tools/check.sh.

Output: numbered findings with file:line, severity (high/medium/low), problem, concrete fix.
Say "no findings" for an empty category. Do not change files or open a pull request.
```
