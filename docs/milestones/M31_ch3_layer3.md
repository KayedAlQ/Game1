# M31 · Chapter 3: Layer 3

**Phase:** Story chapters · **Depends on:** M30 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`, `docs/story/CHAPTERS.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
The founders' layer: stone towers, round tombs, early aflaj, and the sealing chamber boss.

## Task checklist
- [ ] Layer 3 kit and sections
- [ ] Enemies and materials (ancient bronze, carved stone, old falaj tiles)
- [ ] Third-step boss at the sealing chamber
- [ ] Seal stone with hands carved on the inside
- [ ] Third surge (aimed at redesigned districts)
- [ ] Dialogue written by Opus, reviewed by Kayed
- [ ] Bond tier scenes due this chapter
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M31_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `scenes/dungeon/layer_3/*.tscn`
- `data/enemies/layer_3/*.tres`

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
