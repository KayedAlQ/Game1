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
- [x] Data: `CharacterDef`, `AbilityDef` (cost, power, target type, element, tags), `EnemyDef`, `EncounterDef` Resources
- [x] Logic `scripts/logic/battle/`: `BattleState`, `TurnQueue` (speed-based, ties stable), `DamageCalc` (`static func compute(attacker, defender, ability, rng) -> DamageResult`), status effects (guard, stun)
- [x] Battle scene with placeholder primitives, a command menu, target selection, floating damage numbers
- [x] Enemy AI v1: weighted random over the abilities in `EnemyDef`
- [x] Victory: XP/loot result dictionary → `EventBus.battle_finished`; defeat → placeholder game-over
- [x] Seeded RNG so tests are deterministic
- [x] Test data: Humaid + 2 placeholder allies vs 2 'rot-crawler' enemies
- [x] `tools/check.sh` green; screenshots checked
- [x] Codex review prompt written; review run; 8 findings verified & fixed (`docs/reviews/M05_codex_review.md`) (`docs/reviews/M05_codex_prompt.md`), review run, findings checked
- [x] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Build notes (2026-12-01)
- Opus: BattleEngine + rules (TurnQueue, DamageCalc, BattleAI), data classes, `tools/make_battle_data.gd`
  (abilities saved then reloaded so characters/encounters REFERENCE them, not embed copies), InputMode
  autoload (M03 review #7), 38 logic tests incl. a 20-seed fairness check on the shipped data.
- Sonnet subagent: battle screen (arena, command menu, targeting, event playback, end panels), boot button,
  3 scene tests. Reviewed by Opus: gate re-run, screenshot checked, input code read; Opus added
  `tests/battle/test_battle_menu_input.gd` (real ui_* events: cursor targeting, cancel, submenu) because
  the auto-play path bypassed menus.
- Grit = the non-magic resource (GDD §1.2b); magic/Echo arrives in M15.
- Damage: power × atk ÷ (atk + def), ±10%, 5% crit ×1.5, weak ×1.5, resist ×0.5, guard ×0.5; all in
  data/balance/battle.tres.

## Kayed playtest (2026-12-01)
- "Trying to lose takes forever": **measured** first: guard-only party lost after ~26 rounds; basic attacks
  won in ~3 rounds with almost no damage taken. Rot-crawler retuned (HP 38→64, attack 10→28, Gnaw 16→30,
  Spit Rot 14→26): basic play still wins 30/30 seeded fights in ~4 rounds but ends at ~50% party HP;
  guard-only loses in ~11 rounds. Animations ~30% faster (event 0.35→0.25 s, enemy pause 0.6→0.4 s).
  (The "just Guard to lose" instruction was itself the slowest possible way to lose.)
- Camera: third person behind + above the acting hero, over the heads toward the enemies; glides per turn;
  party-wide view on enemy turns. Iterated from screenshots (first pass too low: heroes blocked the enemies).
- Grit doesn't refill during a fight (grit_regen 0).
- Kayed follow-ups: higher; then **over the LEFT shoulder, close, focused on the attacker** (offset −2.3, 3.2, −1.1;
  aim 45% toward the hero); enemy turns pull further back (−8.5, 5.4). Verified per hero with renders + position checks.
- Tests: Grit stays spent; starter fight is dangerous (median party HP after winning < 75%); camera behind/
  above/facing enemies.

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
