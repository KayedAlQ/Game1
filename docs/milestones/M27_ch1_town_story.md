# M27 · Chapter 1: town & story

**Phase:** Story chapters · **Depends on:** M26 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`, `docs/story/CHAPTERS.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
Chapter 1's town-side story: the first district by the blueprints, Mahra, Obaid, Kayed and George joining, Umm Saif's half-lie, Maitha's first sign.

## Task checklist
- [ ] Chapter 1 story beats in town (CHAPTERS.md Ch1)
- [ ] Party joins: Mahra (reluctant), Kayed & George (contract), Obaid (support)
- [ ] Umm Saif's confession scene; half-moon dream event
- [ ] Bond tier-1 scenes for Mahra, Obaid, Kayed, George
- [ ] First district residents and mentors (carpenter, smith, weaver)
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M27_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `data/dialogue/ch1/*.dialogue`
- `scenes/story/ch1/*.tscn`
- `data/chapters/ch1.tres`

## Model / tool routing
| Who | Does |
|---|---|
| Opus | writing |
| Sonnet | assembly |
| Haiku | data entry |
| Codex (Kayed's PC) | milestone review |

## Acceptance criteria
- Chapter 1 town content playable after the prologue
- `check.sh` green

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. Continue from the prologue save and play the town side of Chapter 1.
2. Tell me how each new character lands.
