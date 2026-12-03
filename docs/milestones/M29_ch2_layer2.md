# M29 · Chapter 2: Layer 2

**Phase:** Story chapters · **Depends on:** M28 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`, `docs/story/CHAPTERS.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
The pearling-boom layer: gold, lanterns, feasts frozen mid-celebration, warped. Its enemies and the drowned-banquet boss.

## Task checklist
- [ ] Layer 2 modular kit (grey-box) and sections, shortcuts, safe rooms
- [ ] Layer 2 enemies and materials (pearls, brass, fine cloth, glass)
- [ ] Maitha's sign: the ledger page
- [ ] Second-step boss: the drowned banquet hall
- [ ] Second surge
- [ ] Dialogue written by Opus, reviewed by Kayed
- [ ] Bond tier scenes due this chapter
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M29_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `scenes/dungeon/layer_2/*.tscn`
- `data/enemies/layer_2/*.tres`
- `data/items/layer_2/*.tres`

## Model / tool routing
| Who | Does |
|---|---|
| Opus | writing, bosses, rules |
| Sonnet | level/scene assembly |
| Haiku | data entry |
| Codex (Kayed's PC) | milestone review |

## Acceptance criteria
- Chapter playable start to finish from the previous chapter's save
- All new rules covered by tests
- `check.sh` green

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. Continue from your latest save and play the new content.
2. Tell me the best moment, the weakest moment, and any line that felt off.
