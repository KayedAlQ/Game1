# M10 · Town grey-box: district & plots

**Phase:** Core loop slice · **Depends on:** M09 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
Al-Nadra exists as a grey-box: the square with the Well and one district with fixed plots where you choose what to build.

## Task checklist
- [ ] Town scene: square + Well + the first district (6–8 plots), walkable with Humaid
- [ ] `DistrictDef`, `PlotDef` (size, allowed categories), `BuildingDef` (cost, category, needs water, housing/work slots)
- [ ] Build menu at a plot: pick a building → pay materials → placeholder building appears (persisted)
- [ ] Replace/rework a building (refund part of the cost)
- [ ] Day-slot cost: building uses 1 slot
- [ ] Tests: placement rules, costs, persistence
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M10_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `scenes/town/al_nadra.tscn`
- `scenes/town/plot.tscn`
- `scripts/data/{district_def,plot_def,building_def}.gd`
- `data/town/**/*.tres`
- `scripts/logic/town_rules.gd`
- `scenes/ui/build_menu.tscn`
- `tests/logic/test_town_rules.gd`

## Model / tool routing
| Who | Does |
|---|---|
| Sonnet | implementation |
| Opus | district layout |
| Codex (Kayed's PC) | milestone review |

## Acceptance criteria
- Can build and replace on every plot; costs and slot use correct
- Buildings survive save/load
- `check.sh` green

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. Boot → **New game (debug)** → walk around the square and the district.
2. Build 3 things, replace one, save, reload.
3. Tell me if the town feels like a place even in grey boxes.
