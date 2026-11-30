# M08 · Dungeon kit & building shortcuts

**Phase:** Core loop slice · **Depends on:** M07 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
A grey-box section of Layer 1 built from a modular kit, where Humaid can build a ladder or bridge that stays built forever, plus a rest spot.

## Task checklist
- [ ] Modular kit v0 (grey-box): floor, wall, corner, stair, gap, broken wall, rooftop pieces on a 2 m grid
- [ ] `Buildable` component: a ghost outline at a site, required materials, `build()` → permanent; persisted in `GameState.dungeon.built[id]`
- [ ] Ladder, rope bridge and brace (clears rubble) buildables
- [ ] Rest spot: build + interact → restores HP and (later) Obaid; one per section
- [ ] Layer 1 grey-box section: ~5 minutes to explore, two shortcuts that loop back to the entrance
- [ ] Exit back up the Well (to a town stub)
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M08_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `assets/models/dungeon/kit_greybox/*.tscn`
- `scripts/components/buildable.gd`
- `scripts/data/buildable_def.gd`
- `data/buildables/*.tres`
- `scenes/dungeon/layer_1/section_a.tscn`
- `tests/logic/test_buildables.gd`

## Model / tool routing
| Who | Does |
|---|---|
| Sonnet | kit + buildables |
| Opus | level layout review |
| Blender (headless script / MCP on PC) | optional grey-box kit meshes |
| Codex (Kayed's PC) | milestone review |

## Acceptance criteria
- Built shortcuts persist across save/load and visits
- Shortcuts genuinely shorten the route back
- Rest spot works
- `check.sh` green

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. Boot → **Layer 1 test**. Explore, then build the ladder and the bridge (debug materials are given).
2. Go back up, come down again: are your shortcuts still there?
3. Tell me whether building in the dungeon feels satisfying.
