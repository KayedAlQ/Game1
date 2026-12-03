# Codex review: M10 · Town grey-box (district, plots, site crates, construction)

Paste into Codex (game1 environment, branch claude/original-3d-action-rpg-v081uu). Send the answer to Claude.

```
You are reviewing milestone M10 of "The Echoes Beneath" (Godot 4.7.2, GDScript): Al-Nadra now exists
as a grey-box town (the square with the Well, Umm Saif's house as home/save spot, the Well quarter with
8 fixed plots). Building is done by the town over time: the player plans a building on a plot (free),
fills its site crate (put in from the bag, or "fill from storeroom"; crate contents are reserved), gives
the word (choosing helpers on medium/large buildings), and the builder Ustad Juma builds it over work
shifts as the calendar moves (2 points a shift, helpers 1 each, Humaid 1 if he helps for a slot;
summer = morning shift only). Replace/remove/cancel-mid-build refund half; cancelling a plan before work
returns the whole crate to the storeroom. Construction never moves time: it catches up from a saved
town clock. Save schema v11 adds the town shape.
Read design/gdd/town-district.md (approved; R1–R12, F1–F5) and docs/milestones/M10_town_greybox.md
(incl. "Claude's defaults"), and the 2026-12-03 rows of docs/design/DECISIONS.md.

Review ONLY the M10 changes:
- data: scripts/data/{building_def,plot_def,district_def,worker_def}.gd, tools/make_town.gd, data/town/**
- logic: scripts/logic/town_data.gd, scripts/logic/town_rules.gd, scripts/logic/construction_rules.gd,
  scripts/logic/state_schema.gd + scripts/logic/save_migrations.gd (v11)
- scene/UI: scenes/town/al_nadra.tscn, scripts/town/al_nadra.gd, scripts/town/plot_view.gd,
  scripts/ui/town_menu.gd, scripts/ui/inventory_screen.gd ("In site crates" line)
- routing: scripts/autoload/scene_router.gd (TOWN_SCENE, FIELD_SCENES), scripts/autoload/event_bus.gd
  (town_changed), scenes/main/boot.tscn + scripts/main/boot.gd (New game), tools/check.sh
- review fixes: scripts/player/humaid_controller.gd (hidden prompts never focus), scripts/autoload/calendar.gd
  (run_id, start_new_run, ensure_rewind_point returns an Error)
- tests: tests/logic/test_town_data.gd, test_town_rules.gd, test_construction_rules.gd, test_town_save.gd,
  tests/town/test_al_nadra.gd

Look for, in priority order:
1. Material bookkeeping: any way to duplicate or lose items through crates (put in, fill, change plan,
   cancel plan, work start, replacement refund, remove, cancel mid-build), crates over cost, refunds
   that can pay the new building, bag stack caps on refunds, save/load/rewind in between.
2. Time: shifts credited exactly once (catch_up from the town clock, slot changes, sleep, delves,
   loads, rewinds, migration from v10 at a later day), summer afternoons, Humaid's help shift
   (counted once, cleared, never on a small build or in the evening), the queue (order, skipping
   unready crates, one builder one job), nothing ever moving time.
3. Saving: v11 migration and validation (unknown ids, misfits, crate items/counts, progress range,
   helper caps, one worker on two jobs, queue/plans consistency, help pointing at a real build);
   a hand-edited save that passes validation but breaks the rules.
4. UI/input: the town menu modality (pause lock, InputMode, Esc), menus vs bag/pause/safe-spot menus,
   load while a menu is open, focus/gamepad navigation, readable texts; the plot views redrawing
   correctly; the New game path (state reset, week-1 checkpoint) and the Well (mornings only).
5. Tests: important untested behaviour.

If Godot is available, run: godot --headless --path . --import && bash tools/check.sh.

Output: numbered findings with file:line, severity (high/medium/low), problem, concrete fix.
Say "no findings" for an empty category. Do not change files or open a pull request.
```
