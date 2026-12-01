# M05 · Battle core

**Phase:** Foundations · **Depends on:** M04 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
A working turn-based battle: party vs enemies, turn order by speed, Attack / Skill / Item / Guard, HP and MP, victory and defeat, all driven by data files.

## Carried over from the M03 Codex review (#7)
- **Input action scoping by mode:** exploration vs battle vs menus. RB is `run` in exploration; battle
  actions must not also trigger exploration actions (e.g. an `InputMode` with per-mode action sets).

## Task checklist
- [ ] Data: `CharacterDef`, `AbilityDef` (cost, power, target type, element, tags), `EnemyDef`, `EncounterDef` Resources
- [ ] Logic `scripts/logic/battle/`: `BattleState`, `TurnQueue` (speed-based, ties stable), `DamageCalc` (`static func compute(attacker, defender, ability, rng) -> DamageResult`), status effects (guard, stun)
- [ ] Battle scene with placeholder primitives, a command menu, target selection, floating damage numbers
- [ ] Enemy AI v1: weighted random over the abilities in `EnemyDef`
- [ ] Victory: XP/loot result dictionary → `EventBus.battle_finished`; defeat → placeholder game-over
- [ ] Seeded RNG so tests are deterministic
- [ ] Test data: Humaid + 2 placeholder allies vs 2 'rot-crawler' enemies
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M05_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `scripts/data/*.gd (defs)`
- `data/characters/*.tres`
- `data/abilities/*.tres`
- `data/enemies/*.tres`
- `scripts/logic/battle/*.gd`
- `scenes/battle/battle.tscn`
- `scripts/battle/battle_controller.gd`
- `tests/logic/battle/*.gd`

## Model / tool routing
| Who | Does |
|---|---|
| Opus | battle architecture + damage formula |
| Sonnet | UI + controller |
| Haiku | test data .tres entry |
| Codex (Kayed's PC) | milestone review |

## Acceptance criteria
- Turn order, damage, guard and KO are covered by unit tests
- A full battle is winnable and losable
- All numbers come from `.tres`, none hard-coded
- `check.sh` green

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. Boot → **Battle test**.
2. Win a fight using Attack, Skill and Guard. Then deliberately lose one.
3. Tell me: is the pace OK? Are the menus clear? Anything confusing?
