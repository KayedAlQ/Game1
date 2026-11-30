# M32 · Chapter 3: story

**Phase:** Story chapters · **Depends on:** M31 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`, `docs/story/CHAPTERS.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
Winter in town, Hamdan's ritual, Barghash's name, Umm Saif's betrayal, Saif's fate, Mahra breaks, the blueprints burn, Obaid's spark, the stipend ends.

## Task checklist
- [ ] Winter festival content and romance-deepening scenes
- [ ] Hamdan's ritual reveal
- [ ] Barghash in person (Saif's face): the game's turning-point scene
- [ ] Umm Saif confrontation; Mahra's crisis branch
- [ ] Blueprint burn: overlay removed, `stipend_ended`
- [ ] Obaid's spark awakening battle
- [ ] Dialogue written by Opus, reviewed by Kayed
- [ ] Bond tier scenes due this chapter
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M32_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `data/dialogue/ch3/*.dialogue`
- `scenes/story/ch3/*.tscn`
- `data/chapters/ch3.tres`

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
