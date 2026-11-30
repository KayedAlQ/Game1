# M18 · Party roster & XP

**Phase:** Systems depth · **Depends on:** M17 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
A roster of 5 fighters, 3 in battle, swap between trips, and XP levels.

## Task checklist
- [ ] Roster screen: choose 3 before going down the Well
- [ ] XP and level curves (`data/balance/xp.tres`), stat growth per character
- [ ] Benched characters gain partial XP
- [ ] Level-up screen after battle
- [ ] Tests: XP curve, level-up stats, bench XP
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M18_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `scenes/ui/roster_screen.tscn`
- `scripts/logic/progression.gd`
- `data/balance/xp.tres`
- `tests/logic/test_progression.gd`

## Model / tool routing
| Who | Does |
|---|---|
| Sonnet | implementation |
| Opus | curves |
| Codex (Kayed's PC) | milestone review |

## Acceptance criteria
- Choosing 3 of 5 works; levels rise sensibly
- `check.sh` green

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. Pick different teams for two trips. Level someone up.
2. Tell me if choosing the team feels like a real choice.
