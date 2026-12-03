# M10 · Town grey-box: district & plots

**Phase:** Core loop slice · **Depends on:** M09 · **Spec:** `design/gdd/town-district.md` (approved by Kayed
2026-12-03) · Decisions: `docs/design/DECISIONS.md` rows dated 2026-12-03.

## Goal
Al-Nadra exists as a grey-box: the square with the Well, Umm Saif's house (Humaid's home) and the first
district, **the Well quarter (Fereej al-Bir)**, with 8 fixed plots. Building is something the town does:
Humaid **plans** a building on a plot (free), fills its **site crate** (from the bag or "fill from
storeroom"), gives the word, and **Ustad Juma** (plus helpers on medium/large buildings) builds it over
work shifts as the calendar moves — slower in summer (morning shift only).

## What changed from the first stub
The stub said "pay materials → building appears" and "building uses 1 slot". Kayed's 2026-12-03 decisions
replaced both: plans are free, materials go through a site crate, work takes days and workers, organising
costs no slot, only Humaid *helping* costs a slot.

## Steps (test-first)

### Step 1 — Data
- [x] `BuildingDef` (id, name, category, size, cost, needs_water, housing_slots, work_slots, work_points),
  `PlotDef` (id, district, size, allowed categories, start building, lived in on day 1, position, facing),
  `DistrictDef` (id, names, plots), `WorkerDef` (id, name, role, job line, present from day).
- [x] `tools/make_town.gd` writes `data/town/**.tres`: the 8 buildings (GDD R5), the district with 8 plots
  (R4 table), Ustad Juma (builder) and 4 placeholder neighbours (helpers, each with a job line).
- [x] `TownData` registry (ids → defs, plots in order, helpers pool). Tests: every plot allows ≥ 2 buildings
  of its exact size; day-1 = 3 lived-in houses / 10 people; ids unique; costs use known items.

### Step 2 — Rules + save (pure, `scripts/logic/`)
- [x] `TownRules`: fit (category + exact size), plot state, plan / change / cancel, crate put-in and fill
  from storeroom (F5), word + helpers (caps 0/2/4, busy helpers refused, job line shown), move to front,
  remove (instant, half to the storeroom), cancel mid-build (half to the storeroom), lived-in refusals,
  "In site crates" totals.
- [x] `ConstructionRules`: work shifts passed between two calendar positions (morning + afternoon; summer
  morning only), the catch-up simulation (start jobs at check points in queue order skipping crates that
  aren't full, builder 2 + helper 1 + Humaid 1 per shift, finish, refund the replaced building's half via
  bag-then-storeroom), events for messages. Never moves time itself.
- [x] Save v11: `town = {plots, plans, queue, works, clock, help}`; defaults and migration write the day-1
  houses; validation rejects unknown ids, misfits, bad crates, bad progress, over-cap helpers, one worker
  on two jobs. Migration test.
- [x] Tests for F1–F5 worked examples (GDD), rewind (state restore), refunds, edge cases.

### Step 3 — The town scene
- [x] `scenes/town/al_nadra.tscn` (code-built grey-box, town palette): the square + Well (morning-only
  delve), Umm Saif's house (fixed, the safe spot: save + sleep), the Well quarter's 8 plots, day-1 houses
  standing, chalk plan outlines + site crates, low walls/scaffold rising with progress, finished grey
  boxes popping in, Ustad Juma at the site while working.
- [x] Plot menu (plan · start work + helpers · change · cancel · move to front · help for this slot ·
  remove · cancel build), crate menu (put in · fill from storeroom), modal like the dungeon build menu.
- [x] Construction catches up on every calendar move, on load and on arrival; messages for started /
  finished jobs.
- [x] Bag screen line "In site crates: …".
- [x] The town scene is THE town: boot "New game", the Well's exit and resume go there; the courtyard stays
  as a dev sandbox.

### Step 4 — Finish
- [x] `tools/check.sh` green (town scene in smoke + screenshots); screenshots checked.
- [x] Codex review prompt `docs/reviews/M10_codex_prompt.md`.
- [x] `docs/PROGRESS.md`, DECISIONS, GDD status; commit + push; STOP for Kayed's playtest.

## Claude's defaults (Kayed may overrule after playtest)
- A replacement's half refund comes after the new crate is used up (it can't pay for the new building).
- Changing a plan keeps the crate items the new building also needs; the rest go to the storeroom; the word
  must be given again.
- Removing a building keeps a waiting replacement plan and its crate.
- Helpers are chosen when the word is given; a helper on another queued or running job can't be chosen.
- `EventBus.town_changed(plot_id)` is emitted on every town change (for later HUD/systems).
- Lived-in day-1 houses can't be replaced or removed until residents can move (M12).

## Files touched (planned)
- `scripts/data/{building_def,plot_def,district_def,worker_def}.gd`, `tools/make_town.gd`, `data/town/**`
- `scripts/logic/{town_data,town_rules,construction_rules}.gd`, `scripts/logic/{inventory,state_schema,save_migrations}.gd`
- `scenes/town/al_nadra.tscn`, `scripts/town/*.gd`, `scripts/ui/inventory_screen.gd`
- `scripts/autoload/{event_bus,scene_router}.gd`, boot / Well exit routing
- `tests/logic/test_town_*.gd`, `tests/town/*.gd`, `tools/check.sh`

## Acceptance criteria
- Every plot can take a plan; every non-lived-in plot can be built, replaced and removed.
- Crate rules exact (F5); nothing ever taken from bag/storeroom automatically; cancel before work = all back.
- Build times match F1–F3 (Juma alone: 1 / 2 / 3 days; summer double; helpers per caps).
- Town state (buildings, plans, crates, queue, progress) survives save/load and rewinds with the week.
- `check.sh` green.

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. Boot → **New game** → you start in Al-Nadra. Walk the square, Umm Saif's house and the Well quarter.
   Three houses already stand.
2. At an empty plot: plan a building (e.g. kitchen garden). Look at its crate. Put in materials / "fill from
   storeroom" (use **Home** in the dungeon first for a full bag). Give the word.
3. Pass time (sleep at Umm Saif's house, or go down the Well and come back). Watch it rise and finish.
4. Plan a medium building with helpers; help Ustad Juma yourself for a morning; compare the speed.
5. Replace one building, remove another, cancel a plan with a half-full crate (all back to the storeroom).
6. Save at Umm Saif's house, reload: everything is where it was.
7. Tell me if the town feels like a place even in grey boxes.

## Playtest 1 changes (Kayed, 2026-12-03)
- "It works, but the building should grow more at the start of the day, in the morning." Cause: a work
  shift was credited when it ENDED, so after sleeping nothing had grown until the afternoon. Now a shift's
  work shows as it begins (`ConstructionRules.shifts_between` counts shifts in (from, to]); a job started
  mid-slot works from the next shift; Humaid's help is added at once (`ConstructionRules.help_now`);
  saved `town.help` must be empty. Test: `test_playtest_waking_up_the_building_has_grown`. 440 tests.
