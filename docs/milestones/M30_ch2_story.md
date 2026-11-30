# M30 · Chapter 2: story

**Phase:** Story chapters · **Depends on:** M29 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`, `docs/story/CHAPTERS.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
Bu Majid's ledgers, Alyazia and Shaheen join, Obaid's first translation ('we'), Kayed and George switch sides, the mural.

## Task checklist
- [ ] Bu Majid's district and his confession
- [ ] Alyazia & Shaheen join (recruitment scenes); party rotation now 3 of 5
- [ ] Obaid decoding progression
- [ ] Kayed & George's turn: tearing up the contract
- [ ] End-turn mural reveal
- [ ] Bond tier scenes for Alyazia
- [ ] Dialogue written by Opus, reviewed by Kayed
- [ ] Bond tier scenes due this chapter
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M30_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `data/dialogue/ch2/*.dialogue`
- `scenes/story/ch2/*.tscn`
- `data/chapters/ch2.tres`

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
