# M06 · Field encounters

**Phase:** Foundations · **Depends on:** M05 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
Enemies roam a grey-box dungeon room. Hit one first and you start the battle with an advantage; let it catch you and you're ambushed. You return to the exact same spot afterwards.

## Task checklist
- [x] `FieldEnemy` scene: patrol/chase/give-up states, sight cone, linked `EncounterDef`
- [x] Field strike: Humaid's swing (button) hits a field enemy → `advantage` battle (party acts first); enemy touches you first → `ambush` (enemies act first)
- [x] `SceneRouter`: dungeon → battle → back, restoring player position, defeated enemies removed (by id), short transition effect
- [x] Brief invulnerability after returning
- [x] Grey-box room `scenes/dungeon/test_room.tscn` with 3 enemies
- [x] Tests: encounter-start logic (`advantage`/`normal`/`ambush`) and defeated-enemy persistence
- [x] `tools/check.sh` green; screenshots checked
- [x] Codex review prompt written (review pending) (`docs/reviews/M06_codex_prompt.md`), review run, findings checked
- [x] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Build notes (2026-12-01)
- Opus: `EncounterRules` (strike = advantage; contact from the rear 120° = ambush; else normal),
  `SceneRouter` battle hand-off with fades, `WorldState` + **save schema v2** (first real migration:
  v1 → v2 adds `world.defeated`), battle-scene wiring (Advantage!/Ambush! banner, return or game over),
  placeholder game-over scene, `strike` action (LMB / F / X). 13 tests.
- Sonnet subagent: FieldEnemy (patrol/chase/give-up, sight cone + LOS, engage once), Humaid strike +
  invulnerability blink, test room (3 crawlers), boot button, 11 tests. Reviewed by Opus: gate re-run,
  code read, screenshot → the room was bright blue/purple; Opus re-themed it to Layer 1's look
  (town materials half-withered, darker ambient; ART_STYLE: dark, desaturated, one accent).
- Agent deviations accepted: encounter loaded in `_ready` (a preload caused leak errors at exit),
  chase keeps awareness within 1.25× range without the cone, contact checked every physics frame.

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

## Playtest 1 changes (2026-12-01)
- Chase speed 2.9 m/s < walk 3.2: walking away always escapes. Rear (ambush) arc narrowed to 135°.
- Enemies that spot Humaid stop, show a "!" for 0.6 s, turn to face him, then walk over.
- Strike = 2.2 m forward lunge (0.16 s) with a stretch/lean; hit check live for the whole lunge.
  Touching an enemy mid-swing counts as striking first (advantage).

## Playtest 2 changes (2026-12-01)
- Grit carries over between field battles (GameState `vitals`, save schema v3) and refills only at a rest spot
  (clay water jar on a mat, warm light) near the test room entrance. Battle-test from the boot menu starts full.
- One action button: Space / E / left click / A. Uses what's in focus, otherwise strikes. F removed; no strike in town.
- Noted for later: saving only at save points (rest spots, safe spots in town).

## Playtest 3 changes (2026-12-01)
- Enemy levels (`EnemyDef.level`, crawler = 2; `FieldEnemy.level_override`) vs party level (`Progress`, schema v4).
- LevelGap: party 5+ above → enemy flees after its "!", a first strike (or touching it mid-swing) routs it: no
  battle, XP earned, enemy stays gone. 5+ below → red "!!". Otherwise normal. Test room crawler_c is level 8.
- Saving only at safe spots: SafeSpot (water jar) → Rest · Save · Go back to town · Leave. Pause menu: Resume ·
  Load · Back. Loading restores the saved scene + position (SceneRouter.resume_saved). Courtyard has a home spot.
- Dev: PgUp/PgDn in the test room changes the party level (until XP levels in M18).

## Playtest 4 changes (2026-12-01)
- HP carries between field fights like Grit (KO'd members get up with 1 HP after a win).
- Short rest (dungeon safe spot): 3 per delve, +50% of max HP and Grit. Long rest: "Go back to town (next day)" or
  "Sleep until tomorrow" at home: everyone full, short rests reset, day +1 (EventBus.day_advanced). Schema v5.
