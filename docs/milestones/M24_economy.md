# M24 · Economy: stipend, goods & souq

**Phase:** Systems depth · **Depends on:** M23 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
Money: Al-Muhsin's weekly stipend plus a blueprint bonus, district goods production, and souq trading.

## Task checklist
- [ ] Weekly stipend + blueprint bonus based on alignment
- [ ] Goods production per building per day (dates, cloth, pottery, coffee)
- [ ] Souq: buy/sell with prices from `data/balance/economy.tres`
- [ ] Flag `stipend_ended` hook (used in Chapter 3)
- [ ] Tests: stipend, production, prices
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M24_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `scripts/logic/economy.gd`
- `data/balance/economy.tres`
- `scenes/town/souq.tscn`
- `scenes/ui/shop_screen.tscn`
- `tests/logic/test_economy.gd`

## Model / tool routing
| Who | Does |
|---|---|
| Opus | economy balance |
| Sonnet | implementation |
| Codex (Kayed's PC) | milestone review |

## Acceptance criteria
- Money flows feel generous early; stipend end can be simulated
- `check.sh` green

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. Play 2 weeks and trade at the souq. Use the debug button to end the stipend and see if you can still get by.
2. Tell me if money ever felt stuck.
