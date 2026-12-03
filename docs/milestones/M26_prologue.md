# M26 · Prologue

**Phase:** Story chapters · **Depends on:** M25 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`, `docs/story/CHAPTERS.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
The prologue, playable from New Game: arrival, the fall, the tutorial descent, Mahra, Umm Saif, the letter, the clock.

## Task checklist
- [ ] Scenes/cutscenes per `docs/story/CHAPTERS.md` Prologue beats 1–8
- [ ] Tutorial descent section (movement, field strike, first battle as Humaid alone)
- [ ] Placeholder characters (primitives with names) for Humaid, Maitha, Mahra, Umm Saif, Jaddah Moza
- [ ] Dialogue for all prologue beats (Opus writes, Kayed reviews)
- [ ] Ends on Day 1 of the calendar with the chapter 1 moon on day 45 (DECISIONS 2026-12-03)
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M26_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `data/dialogue/prologue/*.dialogue`
- `scenes/story/prologue/*.tscn`
- `data/chapters/prologue.tres`

## Model / tool routing
| Who | Does |
|---|---|
| Opus | writing + direction |
| Sonnet | scene assembly |
| Codex (Kayed's PC) | milestone review |

## Acceptance criteria
- Playable start to finish with no debug tools, ~1–1.5 h
- `check.sh` green

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. **New Game** and play the prologue.
2. Tell me: did the fall hit you? Did you care about Maitha by the time she fell? Any line that felt wrong?
