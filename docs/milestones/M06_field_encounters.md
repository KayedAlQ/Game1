# M06 · Field encounters

**Phase:** Foundations · **Depends on:** M05 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
Enemies roam a grey-box dungeon room. Hit one first and you start the battle with an advantage; let it catch you and you're ambushed. You return to the exact same spot afterwards.

## Task checklist
- [ ] `FieldEnemy` scene: patrol/chase/give-up states, sight cone, linked `EncounterDef`
- [ ] Field strike: Humaid's swing (button) hits a field enemy → `advantage` battle (party acts first); enemy touches you first → `ambush` (enemies act first)
- [ ] `SceneRouter`: dungeon → battle → back, restoring player position, defeated enemies removed (by id), short transition effect
- [ ] Brief invulnerability after returning
- [ ] Grey-box room `scenes/dungeon/test_room.tscn` with 3 enemies
- [ ] Tests: encounter-start logic (`advantage`/`normal`/`ambush`) and defeated-enemy persistence
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M06_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `scenes/dungeon/field_enemy.tscn`
- `scripts/dungeon/field_enemy.gd`
- `scripts/autoload/scene_router.gd`
- `scripts/logic/encounter_rules.gd`
- `scenes/dungeon/test_room.tscn`
- `tests/logic/test_encounter_rules.gd`

## Model / tool routing
| Who | Does |
|---|---|
| Sonnet | enemy AI + router |
| Opus | transition architecture review |
| Codex (Kayed's PC) | milestone review |

## Acceptance criteria
- Advantage/ambush work and are visible at battle start
- Return to the same position; beaten enemies stay gone
- No double-triggered battles
- `check.sh` green

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. Boot → **Dungeon test room**.
2. Sneak up and strike an enemy (should say 'Advantage!'). Then let one catch you ('Ambush!').
3. Win, check you're back where you were. Tell me if the strike feels fair.
