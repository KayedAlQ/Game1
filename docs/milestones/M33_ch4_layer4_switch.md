# M33 · Chapter 4: Layer 4 + magic switch

**Phase:** Story chapters · **Depends on:** M32 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`, `docs/story/CHAPTERS.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
The prisoners' city, the descendant, the switch from Echo to Obaid's store, prisoners' trust, the material choice.

## Task checklist
- [ ] Layer 4 kit and sections (a city with its own culture, script and music)
- [ ] Secret descendant reveal and trust track
- [ ] Magic switch: `MagicService` moves to Obaid's store (runs out → rest, slow regen)
- [ ] Prisoners' trust: number + flags; taking their materials lowers it; shown subtly
- [ ] Fourth surge
- [ ] Dialogue written by Opus, reviewed by Kayed
- [ ] Bond tier scenes due this chapter
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M33_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `scenes/dungeon/layer_4/*.tscn`
- `scripts/logic/obaid_store.gd`
- `scripts/logic/prisoner_trust.gd`
- `tests/logic/test_obaid_store.gd`
- `tests/logic/test_prisoner_trust.gd`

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
