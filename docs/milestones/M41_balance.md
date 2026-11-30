# M41 · Balance pass

**Phase:** Polish · **Depends on:** M40 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
Tune everything: Echo, economy, deadlines, battles, progression, using the data files and playtest notes.

## Task checklist
- [ ] Collect playtest data (debug log of fights, money, days used per chapter)
- [ ] Tune `data/balance/*` and enemy stats
- [ ] Check every chapter's deadlines with a normal-pace playthrough
- [ ] Ending reachability: playthroughs for Cage, Breaking and Pact
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M41_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `data/balance/*.tres`
- `data/enemies/**`

## Model / tool routing
| Who | Does |
|---|---|
| Opus | balance |
| Sonnet | automation of playthrough sims |
| Codex (Kayed's PC) | milestone review |

## Acceptance criteria
- No chapter feels rushed or empty; all 3 endings reachable on a normal playthrough

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. Play a chapter of your choice normally.
2. Tell me if you ever felt stuck, bored or stressed.
