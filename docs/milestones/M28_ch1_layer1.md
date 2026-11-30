# M28 · Chapter 1: Layer 1 + moon boss → VERTICAL SLICE

**Phase:** Story chapters · **Depends on:** M27 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`, `docs/story/CHAPTERS.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
Layer 1 complete with its boss, the first surge, and the end-turn letter. **The vertical slice (MVP) is complete.**

## Task checklist
- [ ] Full Layer 1 (the recent ruin): all sections, shortcuts, rest spots, Maitha's headscarf sign
- [ ] Layer 1 enemies (3–4 types) and the first-step boss (the cocoon chamber)
- [ ] First surge on its date
- [ ] The end-turn letter scene
- [ ] Balance pass for the slice: about 2–3 hours from New Game to the full moon
- [ ] Slice playtest notes template in `docs/reviews/`
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M28_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `scenes/dungeon/layer_1/*.tscn`
- `data/enemies/layer_1/*.tres`
- `data/encounters/layer_1/*.tres`
- `scenes/story/ch1/boss_*.tscn`

## Model / tool routing
| Who | Does |
|---|---|
| Opus | boss + pacing |
| Sonnet | level assembly |
| Haiku | enemy data |
| Codex (Kayed's PC) | milestone review |

## Acceptance criteria
- Kayed can play New Game → Chapter 1 full moon (~2–3 h) and wants to continue
- `check.sh` green

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. Play the whole slice from **New Game**, ideally in one or two sittings.
2. Fill in `docs/reviews/slice_playtest.md` (what you loved, what dragged, bugs).
3. This is the big checkpoint: we adjust the plan from here (changelog entry).
