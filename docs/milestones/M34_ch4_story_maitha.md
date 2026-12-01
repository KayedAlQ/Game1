# M34 · Chapter 4: story + Maitha

**Phase:** Story chapters · **Depends on:** M33 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`, `docs/story/CHAPTERS.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
The truth, the prisoners speak, and the fight to free Maitha.

## Task checklist
- [ ] Freed Maitha joins Obaid at the back: Yumma's Watch + Yumma's Voice (GDD §1.2c)
- [ ] Jaddah Moza's tale decoded; the magic truth; George's silent day
- [ ] The prisoners speak through Obaid
- [ ] Maitha boss: freeing mechanics (bonds and Rope links matter, not just damage)
- [ ] Maitha's return to town (non-combat helper)
- [ ] Dialogue written by Opus, reviewed by Kayed
- [ ] Bond tier scenes due this chapter
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M34_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `data/dialogue/ch4/*.dialogue`
- `scenes/story/ch4/*.tscn`
- `scenes/battle/bosses/maitha.tscn`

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
