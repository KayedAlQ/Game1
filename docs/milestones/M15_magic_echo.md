# M15 · Magic & Echo

**Phase:** Systems depth · **Depends on:** M14 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
Every fighter has a small spell set; casting fills Echo; high Echo makes tomorrow's enemies stronger; full Echo locks magic; it drains slowly.

## Task checklist
- [ ] Spell sets: Humaid (spark), Mahra (binding thread), Kayed (ward), George (water: 4 spells), Alyazia (wind dive): `AbilityDef` with `uses_magic = true`
- [ ] `MagicService`: Echo value, `can_cast(cost)`, `spend(cost)`, lock when full, `drain_night()`, `scaling_tier() -> int`
- [ ] Next-day enemy scaling by tier (`data/balance/echo.tres`: thresholds 50/75/90 %, multipliers capped)
- [ ] Echo HUD meter + subtle whispers SFX placeholder at high tiers
- [ ] Separate non-magic resource for signatures (stub, filled in M16–M17)
- [ ] Tests: fill/lock/drain/scaling
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M15_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `scripts/autoload/magic_service.gd`
- `scripts/logic/echo_rules.gd`
- `data/balance/echo.tres`
- `data/abilities/spells/*.tres`
- `scenes/ui/echo_meter.tscn`
- `tests/logic/test_echo_rules.gd`

## Model / tool routing
| Who | Does |
|---|---|
| Opus | echo rules + balance |
| Sonnet | spells + UI |
| Haiku | spell .tres entry |
| Codex (Kayed's PC) | milestone review |

## Acceptance criteria
- Echo fills, locks and drains per the GDD
- Tomorrow's enemies scale by tier, capped
- `check.sh` green

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. Cast a lot in one day, sleep, and fight again the next day: enemies should hit harder. Fill Echo completely and confirm magic locks.
2. Tell me if this feels fair or punishing.
