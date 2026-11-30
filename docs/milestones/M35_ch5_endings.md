# M35 · Chapter 5 & endings

**Phase:** Story chapters · **Depends on:** M34 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`, `docs/story/CHAPTERS.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
Final redesign, Umm Saif's choice, the descent, Barghash, earned-ending gating, Cage/Breaking/Pact and the epilogue variants.

## Task checklist
- [ ] Final redesign phase
- [ ] Umm Saif's request and forgiveness choice
- [ ] Descent through the four changed layers (state flags)
- [ ] Barghash final boss
- [ ] `EndingRules.available() -> Array[StringName]` from alignment, water network, housing, bonds, trust; tests for each ending path
- [ ] Three ending sequences + epilogue variants (romance, friendships, districts)
- [ ] Dialogue written by Opus, reviewed by Kayed
- [ ] Bond tier scenes due this chapter
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M35_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `scripts/logic/ending_rules.gd`
- `tests/logic/test_ending_rules.gd`
- `data/dialogue/ch5/*.dialogue`
- `scenes/story/ch5/*.tscn`
- `scenes/battle/bosses/barghash.tscn`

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
