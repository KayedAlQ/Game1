# M11 · Falaj routing

**Phase:** Core loop slice · **Depends on:** M10 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
The core twist: lay falaj channels on a grid from the source, split and gate them, and watch water reach (or fail to reach) buildings. **Playtest checkpoint: is routing fun?**

## Task checklist
- [ ] Grid overlay over the district (toggle **F**), channel pieces: straight, corner, split, gate, cistern
- [ ] `WaterNetwork` logic: flow from source(s) through connected channels; gates; flow capacity; which plots are watered (`func solve(grid) -> Dictionary`)
- [ ] Buildings that need water show wet/dry state; dry ones don't work
- [ ] Channel to the Well counts as 'water to the Well' (for alignment in M12)
- [ ] Placement UX: drag to lay, undo, cost per segment
- [ ] Water VFX placeholder (blue strips that animate)
- [ ] Tests: flow solver (splits, gates, loops, capacity, disconnected pieces)
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M11_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `scripts/logic/water_network.gd`
- `scenes/town/falaj_grid.tscn`
- `scripts/town/falaj_grid.gd`
- `data/town/channel_pieces/*.tres`
- `tests/logic/test_water_network.gd`

## Model / tool routing
| Who | Does |
|---|---|
| Opus | flow solver |
| Sonnet | grid UX |
| Codex (Kayed's PC) | milestone review |

## Acceptance criteria
- Solver passes all tests, including loops and gates
- Laying channels is quick with mouse and gamepad
- Watered/dry state is obvious
- `check.sh` green

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. In the town, press **F** and route water from the source to your buildings. Try splits and a gate.
2. Leave one building dry on purpose.
3. **Most important question of the slice:** is routing water fun and relaxing, or fiddly? Be brutal: we change it now if needed.
