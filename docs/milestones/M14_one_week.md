# M14 · One full week (integration)

**Phase:** Core loop slice · **Depends on:** M13 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
Everything so far joined into one playable week: wake up, choose dungeon or town, salvage, build, route water, majlis, sleep, for 7 in-game days.

## Task checklist
- [ ] Day loop wiring: morning choice menu (Well / town work / rest), evening majlis, night summary screen
- [ ] Dungeon trip consumes Morning+Afternoon; returning shows a haul summary
- [ ] Night summary: day's gains, seal strength change, moon countdown
- [ ] Fix all integration bugs; tune the slice's numbers so a week feels full
- [ ] Smoke test: scripted 7-day auto-play in headless mode (`tools/autoplay_week.gd`)
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M14_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `scenes/main/game_root.tscn`
- `scripts/main/day_loop.gd`
- `scenes/ui/night_summary.tscn`
- `tools/autoplay_week.gd`

## Model / tool routing
| Who | Does |
|---|---|
| Opus | integration |
| Sonnet | UI screens |
| Codex (Kayed's PC) | milestone review |

## Acceptance criteria
- A human can play 7 days without debug tools
- Headless autoplay of 7 days runs clean
- `check.sh` green

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. **New game (debug)** and play a whole week however you like.
2. Tell me: did you want to keep going? What felt like a chore? This shapes everything after.
