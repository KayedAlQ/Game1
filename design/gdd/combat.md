# Combat (turn-based battles, field encounters, party vitals) — Design Document

## Changes 2026-12-03

Kayed decided these today (DECISIONS 2026-12-03, "Combat changes"). The code still does the old
thing until Claude implements them; each is marked **Decided 2026-12-03 — code change pending** below. **All of these were built on 2026-12-03** (gate green, 371 tests).

- **A rout gives full loot.** Routing an outclassed enemy now gives its loot as well as its XP (the
  code gives XP only). Loot follows the normal rule: what doesn't fit in the bag goes to the storeroom.
- **No Retry after a field loss.** Losing a field battle always rewinds to the start of the week; the
  defeat panel's unlimited Retry goes away for field battles (the code still offers it).
- **Ambush stays rear-only.** Contact counts as an ambush only from behind (more than 135° from
  Humaid's facing). This is what the code already does; the open question is closed.

---
**Status**: Implemented (M05–M09) — Reverse-Documented
**Source**: `scripts/logic/battle/`, `scripts/battle/battle_controller.gd`, `scripts/logic/encounter_rules.gd`,
`scripts/logic/level_gap.gd`, `scripts/logic/party.gd`, `scripts/logic/party_vitals.gd`, `scripts/logic/progress.gd`,
`scripts/dungeon/field_enemy.gd`, `scripts/dungeon/dungeon_field.gd`, `scripts/autoload/scene_router.gd`,
`scripts/data/{ability_def,battle_balance,combatant_def,character_def,enemy_def,encounter_def}.gd`, `data/`
**Date**: 2026-12-02
**Verified By**: pending review (Kayed)
**Implementation Status**: Partially implemented — core loop built; magic, signatures, pair attacks, XP curve not yet built
---

**Sources** (design record this document was reconstructed from):
- `docs/design/GDD.md` v1.3 §1 Combat (1.1 Base, 1.2 Signatures, 1.2b Magic, 1.2c Pair attacks, 1.3 Echo), §3.2 Party members, §8 Core loop
- `docs/design/DECISIONS.md` (Kayed's decisions override everything older; quoted below as rules)
- `docs/milestones/M05_battle_core.md` (incl. Kayed playtest 2026-12-01), `docs/milestones/M06_field_encounters.md` (incl. playtests 1–4)
- `docs/reviews/M05_codex_review.md`, `docs/reviews/M06_codex_review.md` (and M07/M08/M09 reviews where they changed combat hand-offs)
- Code and data listed above; tests under `tests/logic/battle/`, `tests/logic/`, `tests/battle/`, `tests/dungeon/`, `tests/autoload/`
- Architecture: `docs/architecture/adr-0001-scene-router-battle-handoff.md`, `docs/architecture/adr-0002-input-and-pause-ownership.md`

> **Reverse-Documentation Notice**
>
> This design document was created **after** the implementation already existed. It describes
> what the code does and what Kayed decided. Where neither says something, this document says
> "unspecified in code" rather than guessing. Player Fantasy is inferred and marked
> `[inferred — confirm]`.

---

## Overview

**Purpose**: Combat is how the party fights what lives down the Well. It has two halves:
real-time **field encounters** (visible enemies in third-person dungeon rooms; who touches whom
first decides the opening) and **turn-based party battles** (Humaid + 2 companions against an
enemy group, speed-ordered turns, Attack / Skills / Items / Guard). Between battles the party's
**HP and Grit carry over** and only come back by resting, so a delve is a resource run.

**Scope (built)**: battle engine and rules (turn order, damage, guard, stun, items, Grit costs,
victory/defeat, XP and loot); battle scene (command menu, targeting, camera, retry); field
enemies (patrol / alert / chase / flee / give up, sight cone + line of sight); openings
(advantage / normal / ambush / rout); level gaps; the field → battle → field hand-off; party
vitals carry-over with short and long rests; party selection (Humaid + 2 of 3 companions);
date cakes taken from the bag; loot into the bag (overflow to the storeroom).

**Out of scope here**: calendar and rewind (Calendar system), inventory rules (Inventory system),
save format (SaveMigrations), safe-room building (Building system). They are listed under
Dependencies.

**Current Implementation**: Pure-logic battle rules in `scripts/logic/battle/` (no nodes; return
event dictionaries) driven and animated by `BattleController`; all battle numbers in
`data/balance/battle.tres` and the `.tres` defs in `data/`. Field side in `FieldEnemy` +
`DungeonField`; the scene hand-off in the `SceneRouter` autoload (ADR-0001).

**Design Intent** (from Kayed's decisions):
- "combat is **turn-based, Persona-style** instead of real-time. Explore dungeons in real time in
  third person with visible enemies; first strike on the field gives an advantage, an ambush gives
  a disadvantage; battles are turn-based party combat. The battle twist is our own" (DECISIONS 2026-11-30).
- Battles must be dangerous: the starter fight was retuned after Kayed's M05 playtest ("Trying to
  lose takes forever") so basic play wins but ends around half party HP.
- Skills are a real choice: "Grit doesn't refill during a fight" (DECISIONS 2026-12-01).
- Attrition across a delve: "HP and Grit both carry between fights" with D&D-style rests
  (DECISIONS 2026-12-01, "Rests, D&D style").

---

## Player Fantasy

`[inferred — confirm]` Sneaking up on a crawler in the dark and landing the first hammer blow
should feel like earning the fight on your terms ("Advantage! You struck first."); being caught
from behind should sting ("Ambush!"). In the battle itself the party should feel small and
pressed: every Grit point spent and every date cake eaten is gone until the next water jar, so
the player weighs pushing deeper against turning back. Once the party has clearly outgrown an
area, weak enemies run from Humaid and a single swing scatters them — the player feels their
growth without grinding through trivial battles.

---

## Detailed Rules

### R1. Party in battle
- Rule: "Party swap in safe rooms: Humaid + 2 companions" (DECISIONS 2026-12-02).
- `Party.ROSTER = ["humaid", "mahra", "kayed", "george"]`, `Party.LEADER = "humaid"`, `Party.SIZE = 3`,
  `Party.DEFAULT = ["humaid", "mahra", "kayed"]`. Stored in `GameState.data["party"]`; `[]` means default.
- A stored party is valid only if it has exactly 3 text ids, all on the roster, Humaid first, no
  duplicates (`Party.problem()`); otherwise the default is used.
- Field battles use `Party.members()` (the chosen party); the boot-menu practice battle uses
  `PartyVitals.DEFAULT_PARTY` (Humaid, Mahra, Kayed), starts full, and has its own 3 date cakes.
- **George is a placeholder fighter**: his skill Tide Lash is "Placeholder until his water magic
  (M17)" (`data/abilities/tide_lash.tres`).
- GDD §1.1 says 3 fighters "from a roster of 5, plus Obaid as non-combat support". Built: a roster
  of 4; Alyazia & Shaheen and Obaid's support role are **Not yet built (M18 recruitment; Obaid M15+)**.
- Party size in battle: party_size = len(Party.members()); if somehow empty, the controller falls back to Humaid alone.

### R2. Combatants and abilities (data)
- `CombatantDef`: `max_hp, max_grit, attack, defense, magic, resistance, speed, abilities, weak, resist`.
  `CharacterDef` adds nothing yet. `EnemyDef` adds `ai_weights, level, xp, loot`.
- `AbilityDef`: `kind` (attack/skill/item/guard — menu grouping), `target`
  (single_enemy/all_enemies/single_ally/all_allies/self), `effect` (damage/heal/guard/stun),
  `power`, `stat` (physical/magic), `element`, `accuracy`, `status_chance`, `cost`,
  `cost_resource` (only `grit` is valid; `echo` arrives in M15), `item_id`.
- `AbilityDef.validate()` rejects unknown targets/effects, negative cost or power, and a cost with
  an unknown resource; invalid abilities are never offered (M05 review #2).
- Shipped party kits (each: Strike, one skill, Guard, Date Cake):

| Character | HP | Grit | Atk | Def | Mag | Res | Spd | Skill (cost 4 Grit) |
|---|---|---|---|---|---|---|---|---|
| Humaid | 60 | 10 | 11 | 8 | 9 | 8 | 8 | Hammer Blow: power 16, stun 40% |
| Mahra | 64 | 10 | 13 | 9 | 7 | 8 | 9 | Rope Lash: power 11, all enemies |
| Kayed | 80 | 10 | 14 | 12 | 6 | 9 | 6 | Shoulder Charge: power 26 |
| George | 58 | 12 | 8 | 8 | 14 | 11 | 7 | Tide Lash: power 22, magic, water |

  (Values not present in a `.tres` are the `CombatantDef` script defaults: Grit 10, Def 8, Res 8.)
- Strike: power 18, physical. Guard: self, "halve damage until your next turn". Date Cake: item,
  single ally, heal 30.
- Rule: "Hammer Blow feels like a weaker Strike (16 power + stun chance vs Strike 18). Give
  Humaid's skills their own identity in Signatures I/II (M16–M17); not now." (DECISIONS 2026-12-02).
- Enemy: Rot-crawler — HP 64, Grit 0, Atk 28, Def 6, Mag 8, Res 6, Spd 7, level 2, XP 12,
  loot 1 coral stone, weak to water; Gnaw (power 30, physical, weight 3) and Spit Rot (power 26,
  magic, weight 1). Encounter `crawlers_two` = two Rot-crawlers.

### R3. Turn order and rounds
- Each round, all living units are sorted by `speed` descending; ties → party before enemies, then
  line-up order (`TurnQueue.build`).
- Opening only affects **round 1**: `advantage` → round 1 contains only party units;
  `ambush` → round 1 contains only enemy units; `normal` → everyone. From round 2 on, everyone acts.
- When a unit becomes the actor (turn start): its `guard` status is removed, it regains
  `grit_regen` Grit (shipped 0), and if stunned it loses that turn (stun counter −1).
- KO'd units are skipped. When the queue is exhausted, a new round starts and a `round` event is emitted.

### R4. Commands (party turn)
- Main menu: **Attack** (first `kind=attack` ability), **Skills** (submenu), **Items** (submenu,
  shows stock `xN`), **Guard**. Entries are disabled when not usable; confirming a disabled entry
  shows "Can't use that right now."
- An ability is usable when it is valid data, its Grit cost ≤ current Grit, its item is in stock (>0),
  and it has at least one legal target (`BattleEngine.available_abilities`).
- Targets: enemy abilities target living foes; ally abilities target living allies (so a KO'd ally
  cannot be healed or revived — there is no revive in the data); `all_*` hits every legal target.
- A party member with no usable action passes automatically (`pass_turn`, reason `no_action`) instead of
  showing a dead menu (M05 review #1). Same for enemies.
- No "Run/Escape" command exists. Fleeing a battle is unspecified in code.

### R5. Enemy AI (v1)
- Weighted random over the enemy's *available* abilities using `EnemyDef.ai_weights` (missing = 1.0,
  negatives treated as 0). Single-target abilities pick a uniformly random legal target.

### R6. Statuses
- **Guard**: set on self; halves damage taken (`guard_mult`) until the guarder's next turn start.
- **Stun**: `effect = stun` abilities deal damage and then, if the target survived and the hit did
  not miss, roll `status_chance`; on success the target gets `stun = stun_turns` (shipped 1) and
  loses its next turn. A KO clears all statuses.

### R7. Grit (non-magic resource)
- Grit is the non-magic resource of GDD §1.2b (M05 build notes). Skills cost Grit.
- Rule: "Grit doesn't refill during a fight (balance grit_regen 0)" (DECISIONS 2026-12-01).
- Magic / Echo: **Not yet built (M15)**. `cost_resource = echo` is rejected by validation today.

### R8. Victory, defeat, rewards
- Victory: all enemies KO'd. Defeat: all party members KO'd.
- `result()` = `{outcome, xp, loot, rounds}`; XP and loot only on victory.
- Victory panel shows XP and what actually arrived in the bag; overflow line:
  "Bag full: … sent to the storeroom". Rule: "one-time rewards (battle loot …) never vanish — what
  doesn't fit goes to the storeroom and the message says so" (DECISIONS 2026-12-02, M09).
- Field victory commits **once** on acceptance (`_commit_victory`): vitals stored, used battle items
  removed from the bag, loot given, XP added to `Progress`.
- Rule: "A lost or retried battle spends nothing (HP, Grit and items roll back together)"
  (DECISIONS 2026-12-02).
- Defeat panel offers **Continue** only in a field battle — **no Retry after a field loss** (Kayed;
  built 2026-12-03): a field defeat always rewinds to the start of the week. Retry is kept only in dev/test
  battle scenes through `BattleController.allow_retry` (default false; set by
  `scenes/battle/practice_battle.tscn`, the boot-menu practice battle; forced off for any battle handed over
  by `SceneRouter.start_battle`). Retry restarts the same fight from the same saved vitals and bag (new seed;
  with a fixed seed, seed+1). Continue after a field defeat sets the game-over
  reason `defeat`, and SceneRouter goes to the game-over scene, whose "Wake at the start of the week"
  rewinds to the weekly autosave (Calendar). Rule: "Lost battles also rewind to the week's start"
  (DECISIONS 2026-12-02).
- `EventBus.battle_finished(result)` is emitted once per battle when the player continues.

### R9. Field enemies
- States: PATROL → (sees Humaid) ALERT ("!" for `ALERT_TIME` 0.6 s, turns to face him) → CHASE, or
  FLEE if outclassed → GIVE_UP (lost sight for `give_up_time`) → back home → PATROL.
- Sight: within `sight_range` (8 m), within the half-angle cone `sight_angle_deg` (60°), and a clear
  world ray; while chasing/fleeing the cone is ignored and range extends to `CHASE_AWARENESS` × range.
- Chase speed 2.9 m/s < Humaid's walk 3.2 m/s: "walking away always escapes" (M06 playtest 1).
- Out of sight, a chaser heads for the last seen point (M06 review #8).
- Flee must gain `FLEE_PROGRESS` 0.3 m per `FLEE_STUCK_TIME` 1 s; otherwise it tries one side along
  the wall, then the other, then gives up (M06 review #8).
- An enemy engages once; a refused engagement is released so it may engage later.

### R10. Openings (field → battle)
- Humaid's swing: a 2.2 m forward lunge over 0.16 s; hit window 0.22 s; cooldown 0.45 s. One action
  button (Space / E / left click / A) interacts with what's in focus, otherwise swings (dungeon only)
  (DECISIONS 2026-12-01).
- Strike candidates need a clear world ray from Humaid's chest to the enemy (M06 review #7).
- One swing resolves at most one enemy: both the hit check and contact call `claim_strike()` (M06 review #4).
- `EncounterRules.opening(struck_first, facing, to_enemy, outclassed)`:
  struck first → `advantage` (or `rout` if outclassed); contact from the rear arc → `ambush`;
  any other contact → `normal`. Touching an enemy mid-swing counts as striking first.
- Rule: "ambush stays rear-only" (DECISIONS 2026-12-03). Only contact from behind is an ambush, not
  every "get hit first" as the older GDD text said. Code already matches.
- The battle shows "Advantage! You struck first." / "Ambush! They caught you off guard!".
- Room-triggered fights (the monster pit's bell, `start_room_battle`) always open `normal` and mark no field enemy.

### R11. Level gaps
- Rule: "party ≥5 levels above an enemy → it flees, and a first strike routs it (instant win + XP,
  no battle). Within 4 levels → normal. Enemy ≥5 above → red '!!' (too strong)." (DECISIONS 2026-12-01).
- A **rout**: no battle; XP = encounter's total XP added to `Progress`; enemy marked defeated; message
  "Routed! +N XP · <loot>" (`Inventory.given_text`, incl. "(bag full: … sent to the storeroom)"). A rout
  gives **full loot** (Kayed; built 2026-12-03): `EncounterDef.total_loot()` (the same Σ of `EnemyDef.loot`
  as a victory) through `Inventory.give` (bag first, overflow to the storeroom).
- A **deadly** enemy only changes its alert (red "!!"); its behaviour and stats are unchanged.
- Party level is one shared number in `Progress` (schema v4); per-member levels and the XP curve are
  **Not yet built (M18)**. Until then XP only accumulates and the level is changed by a dev key
  (PgUp/PgDn in dungeon fields).

### R12. Party vitals and rests
- Rule: "Rests, D&D style: HP and Grit both carry between fights. Short rest at a dungeon safe spot:
  3 per delve, +50% of max HP and Grit. Long rest = going back to town (or sleeping at home): all
  full, short rests reset … KO'd members get up with 1 HP after a won fight." (DECISIONS 2026-12-01).
- Rule: "Enemy respawn: beaten field enemies come back after a long rest" (DECISIONS 2026-12-02).
- Saved in `GameState.data["vitals"]` (`{id → {hp, grit}}`, missing = full) and `["delve"]`
  (`short_rests_left`). The time a long rest costs is the Calendar's job (coming up from the Well =
  evening of the same day; sleeping = next morning — DECISIONS 2026-12-02 Calendar).
- Battle start reads the stored vitals; the engine clamps carried HP to at least 1.

### R13. Hand-off and return
- The field freezes (Humaid input off, enemies' physics off) and asks `SceneRouter.start_battle`; the
  battle scene takes the setup; on victory the router marks the enemy defeated and fades back to the
  same scene; Humaid reappears at the saved position and yaw, invulnerable for `RETURN_INVULNERABLE`
  2 s, with "Victory!". Full rules in ADR-0001; input/pause ownership in ADR-0002.

### R14. Battle presentation (as built)
- Camera: "third person, behind + above the acting hero, over the party toward the enemies"
  (DECISIONS 2026-12-01); later "over the LEFT shoulder, close, focused on the attacker", pulling
  back behind the whole party on enemy turns (M05 playtest). Grey-box primitives; floating numbers.

### Persistence summary
- Saved: party (`party`), vitals (`vitals`, schema v3), level/XP (`progress`, v4), short rests (`delve`, v5),
  defeated field enemies (`world.defeated`, v2). Current save schema: `SaveMigrations.CURRENT = 10`.
- Not saved: anything inside a battle (a battle is never saved mid-fight; the seed is kept only for replay).

---

## Formulas

Variables come from `AbilityDef` (ability), `CombatantDef` (attacker/defender), `BattleBalance`
(`data/balance/battle.tres`). `rng` is the battle's seeded `RandomNumberGenerator`.

### F1. Damage (`DamageCalc.compute`)
```
if accuracy < 1 and rng.randf() >= accuracy:  miss → amount = 0
A = attacker.magic      if stat == magic else attacker.attack
D = defender.resistance if stat == magic else defender.defense
x = power × A / max(A + D, 1)
if variance > 0:          x ×= 1 + rng.randf_range(−variance, +variance)
if rng.randf() < crit_chance:  x ×= crit_mult              (crit)
if element != none:
    if element in defender.weak:        x ×= weak_mult      (weak takes precedence)
    elif element in defender.resist:    x ×= resist_mult
if defender is guarding:  x ×= guard_mult
amount = max(1, round(x))                                   (a hit always does ≥ 1)
```
Shipped: variance 0.1, crit_chance 0.05, crit_mult 1.5, weak_mult 1.5, resist_mult 0.5, guard_mult 0.5.

Worked examples (no crit, before ±10%):

| Attack | Calculation | Result |
|---|---|---|
| Humaid Strike → Rot-crawler | 18 × 11 / (11 + 6) | 11.6 (≈ 10–13) |
| Humaid Hammer Blow → crawler | 16 × 11 / 17 | 10.4 |
| Kayed Shoulder Charge → crawler | 26 × 14 / 20 | 18.2 |
| Mahra Rope Lash → each crawler | 11 × 13 / 19 | 7.5 |
| George Tide Lash → crawler (weak) | 22 × 14 / 20 × 1.5 | 23.1 |
| Crawler Gnaw → Humaid | 30 × 28 / 36 | 23.3 |
| Crawler Gnaw → guarding Kayed | 30 × 28 / 40 × 0.5 | 10.5 |
| Crawler Spit Rot → George | 26 × 8 / 19 | 10.9 |

### F2. Stun chance
```
P(stun) = accuracy × status_chance        (only if the target survives the hit)
stun duration = stun_turns                (shipped 1 → loses its next turn)
```
Hammer Blow: accuracy 1.0, status_chance 0.4 → 40% per surviving hit.

### F3. Healing
```
item heal  (item_id set): amount = power
skill heal (no item_id):  amount = round(power × user.magic × heal_magic_scale)   (shipped 0.1)
applied = min(max_hp, hp + amount) − hp     (shown amount is what was actually restored)
```
Date Cake: +30 HP. No skill heal ships yet.

### F4. Grit
```
on use:        grit −= cost                    (only if cost ≤ grit)
at turn start: grit = min(max_grit, grit + grit_regen)      (grit_regen = 0 → no refill)
```

### F5. Turn order
```
order(round) = living units (filtered by opening if round == 1),
               sorted by speed desc, then party before enemy, then line-up index
```
Shipped order in a default fight: Mahra 9 → Humaid 8 → crawler 7, crawler 7 (George 7 would go
before both crawlers on the tie) → Kayed 6.

### F6. Opening
```
struck_first and outclassed → rout
struck_first                → advantage
contact: angle = |angle_to(facing_xz, to_enemy_xz)| in degrees
         angle > REAR_ARC_DEG (135°) → ambush, else normal
         (degenerate zero vectors → normal)
```

### F7. Level gap
```
enemy_level = level_override if > 0 else max(1, max(e.level for e in encounter))
gap = party_level − enemy_level
gap ≥ OUTCLASS (5)   → outclassed (flees; first strike routs)
−gap ≥ DANGER (5)    → deadly (red "!!")
otherwise            → even
```

### F8. XP and loot
```
battle XP (victory) = Σ enemy.xp over the encounter's enemies
rout XP             = encounter.total_xp()  (same sum)
Progress.xp += max(0, XP)
loot = Σ per item id over enemies' EnemyDef.loot
rout loot           = EncounterDef.total_loot() = same Σ as victory loot (built 2026-12-03)
```
crawlers_two: 24 XP, 2 coral stone. No level-up formula exists yet (**Not yet built (M18)**);
`Progress.MAX_LEVEL = 99`.

### F9. Vitals and rests
```
battle start:   hp = clamp(stored_hp, 1, max_hp);  grit = clamp(stored_grit, 0, max_grit)
                (missing entry = full)
after a win:    stored_hp = max(hp, 1);  stored_grit = grit
short rest:     hp   = min(max_hp,   hp   + ceil(max_hp   × SHORT_REST_FRACTION))
                grit = min(max_grit, grit + ceil(max_grit × SHORT_REST_FRACTION))
                short_rests_left −= 1      (refused when 0)
long rest:      vitals cleared (= full); short_rests_left = SHORT_RESTS_PER_DELVE; enemies respawn
```

### F10. Encounter rates
There are **no random encounter rates**: every battle comes from a visible field enemy touching or
being struck by Humaid, or from a room trigger (monster pit).

---

## Edge Cases

**Handled in code**:
- A party member or enemy with no legal action passes with reason `no_action` (not shown as "Stunned") — M05 review #1.
- Invalid ability data is never offered and never spends resources — M05 review #2.
- Seed 0 is a valid fixed seed; the used seed is reported for replay — M05 review #3.
- Engine rejects an action (e.g. skill became unaffordable after the menu opened): the menu is rebuilt with "Can't do that right now." — M05 review #4.
- Retry after defeat resets all flow state; only one result is reported — M05 review #5.
- Rapid confirm during playback performs one action.
- A multi-target finisher that KOs the last two enemies ends cleanly (one `end`, no new round).
- Battle freed mid-animation under an open menu: InputMode token release restores exploration — M05 review #7.
- Healing cannot exceed max HP; KO'd allies are not legal heal targets.
- Damage never below 1 on a hit; a miss is 0.
- A guarded unit's guard expires at its own next turn start, even if never hit.
- Load during the battle fade is refused; the battle proceeds — M06 review #1.
- Stale/unknown battle token on `finish_battle` is ignored — M06 review #2.
- Failed scene change rolls back the hand-off and the field regains control — M06 review #2.
- One swing never resolves two enemies; disabling input disarms the swing — M06 review #4.
- Hammer cannot engage through a wall — M06 review #7.
- Fleeing enemy cornered against a wall gives up instead of running in place — M06 review #8.
- An enemy contact while something else owns Humaid (a hand-off, a ladder, a room door) is released and never starts a battle.
- Humaid invulnerable for 2 s after returning from a battle, so the same spot can't re-trigger instantly.
- KO'd member after a won battle gets up with 1 HP; carried HP 0 cannot start a battle (clamped to 1).
- Bag full on victory: loot overflow goes to the storeroom — M09 review #1.
- Items used in a battle are measured from the attempt's start snapshot, not the live bag — M09 review #2.
- Short rest with none left: refused, nothing changes.
- Malformed stored party falls back to the default party.

**Not handled / unspecified in code**:
- Fleeing from a battle: no command exists; unspecified.
- Reviving a KO'd member mid-battle: no ability targets KO'd allies; unspecified.
- ~~Rout gives XP but no loot.~~ Kayed decided 2026-12-03 that a rout gives full loot — built 2026-12-03.
- ~~Field defeat offers unlimited Retry.~~ Kayed decided 2026-12-03 there is no Retry after a field loss — built 2026-12-03 (Retry only where `allow_retry` is set: the practice battle).
- Deadly ("!!") enemies differ only in alert colour; any stat/behaviour difference is unspecified.
- Stun on an already-stunned target resets the counter to `stun_turns` (no stacking); intent unspecified.
- Practice battle (boot menu) uses its own 3 date cakes and full vitals, writes nothing back.

---

## Dependencies

**Technical (code)**:
- `SceneRouter` (autoload): field ↔ battle hand-off, tokens, fades, resume — ADR-0001.
- `InputMode` (autoload) + `PauseLock`: input scoping and pause ownership — ADR-0002.
- `GameState` / `SaveMigrations`: `party`, `vitals`, `progress`, `delve`, `world.defeated` keys.
- `WorldState`: defeated-enemy ids per scene; `respawn_all()` on long rest.
- `Inventory` / `Items`: date cakes come from the bag (consumables); loot `give()` with storeroom overflow.
- `Calendar`: game-over reason, weekly rewind after defeat, long rest time cost, rewind checkpoint after return.
- `EventBus`: `battle_finished(result)`.
- `HumaidController`: strike lunge, `claim_strike()`, invulnerability, `input_enabled`.
- `DungeonField`: owns field enemies, routs, hand-off freeze, travel ownership, safe spot.
- `SafeSpot` / safe-spot menu: short rest, save, go back to town (long rest).

**Design (other systems)**:
- Calendar & time (GDD §5): time cost of long rests; rewind on defeat.
- Dungeon exploration (GDD §6): rooms, safe spots, monster pit room battle.
- Crafting & economy (GDD §7): date cakes, loot materials.
- Progression (GDD §3): XP curve and per-member levels (M18); bond skills (M21–M22).
- Party / relationships (GDD §4): companion choice; pair attacks tied to bonds.

**Content**:
- `data/characters/*.tres`, `data/abilities/*.tres`, `data/enemies/*.tres`, `data/encounters/*.tres`,
  `data/balance/battle.tres`, `data/items/date_cake.tres`. Generator: `tools/make_battle_data.gd`.
- Scenes: `scenes/battle/battle.tscn`, `scenes/dungeon/field_enemy.tscn`, `scenes/main/game_over.tscn`.

**Not yet built (depends on future milestones)**:
- Magic / Echo resource and Obaid's store — Not yet built (M15).
- Character signatures (Tinker, Rope, Bulwark, Water magic, Mark), pair gauge and follow-ups — Not yet built (M16–M17).
- Party recruitment by story, XP curve, per-member levels — Not yet built (M18).
- Bond battle skills — Not yet built (M21–M22); pair unlocks with bonds (M22); Maitha's support (M34); pair numbers tuned (M41).

---

## Tuning Knobs

| Parameter | Current value | Where | Rationale / source |
|---|---|---|---|
| `variance` | 0.1 | `data/balance/battle.tres` | M05 build notes |
| `crit_chance` / `crit_mult` | 0.05 / 1.5 | `data/balance/battle.tres` | M05 build notes |
| `weak_mult` / `resist_mult` | 1.5 / 0.5 | `data/balance/battle.tres` | M05 build notes |
| `guard_mult` | 0.5 | `data/balance/battle.tres` | Guard "halve damage" |
| `stun_turns` | 1 | `data/balance/battle.tres` | M05 |
| `heal_magic_scale` | 0.1 | `data/balance/battle.tres` | no skill heal ships yet |
| `grit_regen` | 0 (script default; not written in the .tres) | `scripts/data/battle_balance.gd` / `battle.tres` | Kayed: Grit doesn't refill in a fight |
| Character stats / kits | see R2 | `data/characters/*.tres` | M05 |
| Ability power / cost / status_chance | see R2 | `data/abilities/*.tres` | Hammer Blow per Kayed 2026-12-02 |
| Rot-crawler HP/Atk, Gnaw, Spit Rot | 64 / 28, 30, 26 | `data/enemies/rot_crawler.tres`, abilities | M05 playtest retune (was 38/10, 16, 14) |
| Enemy AI weights | Gnaw 3, Spit Rot 1 | `data/enemies/rot_crawler.tres` | M05 |
| Enemy level / XP / loot | 2 / 12 / 1 coral stone | `data/enemies/rot_crawler.tres` | M06 playtest 3 |
| `FieldEnemy.level_override` | 0 (test room crawler_c = 8) | scene export | M06 playtest 3 |
| `REAR_ARC_DEG` | 135° | `scripts/logic/encounter_rules.gd` | M06 playtest 1 (was 120°) |
| `LevelGap.OUTCLASS` / `DANGER` | 5 / 5 | `scripts/logic/level_gap.gd` | Kayed 2026-12-01 |
| `sight_range` / `sight_angle_deg` | 8 m / 60° | `FieldEnemy` exports | M06 |
| `move_speed` / `chase_speed` | 2.2 / 2.9 m/s | `FieldEnemy` exports | chase < walk 3.2 (M06 playtest 1) |
| `give_up_time`, `patrol_radius` | 2.5 s, 4 m | `FieldEnemy` exports | M06 |
| `ALERT_TIME`, `CHASE_AWARENESS` | 0.6 s, 1.25× | `FieldEnemy` consts | M06 playtest 1 |
| `FLEE_PROGRESS` / `FLEE_STUCK_TIME` | 0.3 m / 1 s | `FieldEnemy` consts | M06 review #8 |
| Strike `DASH_DISTANCE` / `DASH_TIME` / `STRIKE_WINDOW` / `STRIKE_COOLDOWN` | 2.2 m / 0.16 s / 0.22 s / 0.45 s | `scripts/player/humaid_controller.gd` | M06 playtest 1 |
| `RETURN_INVULNERABLE` | 2.0 s | `scripts/dungeon/dungeon_field.gd` | M06 |
| `SHORT_RESTS_PER_DELVE` / `SHORT_REST_FRACTION` | 3 / 0.5 | `scripts/logic/party_vitals.gd` | Kayed 2026-12-01 ("tunable") |
| `Party.ROSTER` / `DEFAULT` / `SIZE` | 4 / Humaid+Mahra+Kayed / 3 | `scripts/logic/party.gd` | Kayed 2026-12-02 |
| Practice-battle items | `{"date_cake": 3}` | `BattleController.items` export | M05 |
| `EVENT_DELAY` / `ENEMY_PAUSE` | 0.25 s / 0.4 s | `scripts/battle/battle_controller.gd` | M05 playtest (~30% faster) |
| Camera offsets | (−2.3, 3.2, −1.1) / (−8.5, 5.4, 0) | `battle_controller.gd` consts | M05 playtest |
| `SceneRouter.FADE_TIME` | 0.25 s | `scripts/autoload/scene_router.gd` | M06 |

**Balance concerns noted (observations only)**:
- Hammer Blow is weaker than Strike by design until M16–M17 (Kayed).
- The coding standard asks gameplay values to be data-driven; the field-side numbers (level gap,
  rear arc, rests, strike) are code constants/exports, while battle numbers are in `.tres`.
- M05 measured: basic play wins 30/30 seeded fights in ~4 rounds ending ~50% party HP; guard-only loses in ~11 rounds.

---

## Acceptance Criteria

**What exists (each with its covering test)**:
- Turn order is by speed with stable ties; advantage makes round 1 party-only; ambush makes round 1 enemy-only; KO'd units skip —
  `tests/logic/battle/test_turn_queue.gd`, `test_battle_engine.gd::test_first_actor_is_fastest`, `::test_ambush_lets_enemies_open`.
- Damage formula, weakness/resistance/guard multipliers, minimum 1, seeded variance within bounds, misses —
  `tests/logic/battle/test_damage_calc.gd`.
- Guard halves the next hit and then expires; skills cost Grit; stun skips a turn; unaffordable skills and out-of-turn actions are refused;
  items heal and are consumed; same seed replays identically; KO'd targets are invalid; invalid ability data never offered; no-action passes —
  `tests/logic/battle/test_battle_engine.gd`.
- A battle is winnable and losable — `test_battle_engine.gd::test_party_wins_against_weak_enemies`, `::test_party_can_lose`,
  `tests/battle/test_battle_controller.gd::test_defeat_shows_game_over_panel`.
- Shipped balance numbers live in the data file — `test_battle_engine.gd::test_shipped_balance_stores_its_numbers`.
- Grit does not refill during a fight; the starter fight is dangerous (median party HP after winning < 75%); basic play wins in a few rounds —
  `tests/logic/battle/test_shipped_data.gd`.
- Menus: cursor targeting, cancel spends nothing, skills submenu, WASD navigation, item target shown — `tests/battle/test_battle_menu_input.gd`;
  unaffordable skill disabled — `test_battle_controller.gd::test_menu_disables_unaffordable_skill`.
- Flow robustness (seed reported, rapid confirm acts once, rejected action keeps the menu, no-action party doesn't stall, defeat → retry reports once,
  teardown under a menu restores exploration) — `tests/battle/test_battle_transitions.gd`.
- Camera behind/above the party facing the enemies — `tests/battle/test_battle_camera.gd`.
- Openings: strike = advantage, front contact = normal, rear contact = ambush, arc boundary, degenerate vectors, outclassed strike = rout,
  level-gap classes — `tests/logic/test_encounter_rules.gd`.
- Field enemy behaviour (spot then approach, chase slower than walking, escape, sight cone/range/walls, give up, engage once, invulnerable player
  ignored, outclassed flees/routs, deadly red alert, cornered flee gives up, last-seen chase) — `tests/dungeon/test_field_enemy.gd`.
- Field round trip: strike requests an advantage battle; defeated enemy absent; return places Humaid invulnerable and removes the enemy;
  rout without battle; refused battle gives control back — `tests/dungeon/test_test_room.gd`.
- Router hand-off (records return point, victory marks defeated, defeat doesn't, return consumed once, load during fade refused, wrong/stale token
  ignored, resume fallback, failed scene change rolls back) — `tests/autoload/test_scene_router_battle.gd`.
- Vitals: missing = full, clamping, short rest +50% limited to 3, long rest refills/resets/respawns without moving time, KO'd member gets up with 1 HP,
  engine starts with carried Grit, save/load and migrations, PauseLock — `tests/logic/test_party_vitals.gd`.
- Field battle uses and keeps carried Grit; practice battle starts full; eaten date cake leaves the bag and loot arrives; consumption measured from
  the start snapshot; full-stack loot to the storeroom; defeat and retry roll the attempt back — `tests/battle/test_battle_controller.gd`.
- Party: default when empty, swap in George, invalid choices refused, field battle uses the chosen party — `tests/logic/test_party.gd`.
- Gate: `bash tools/check.sh` green.

**What's missing (not yet built)**:
- Magic / Echo resource — Not yet built (M15).
- Signatures, pair gauge, pair attacks, follow-ups — Not yet built (M16–M17; bonds M22; Maitha M34; tuning M41).
- XP curve, per-member levels, story recruitment, Alyazia & Shaheen, Obaid support — Not yet built (M18 and later).

**Definition of done for this system (as currently scoped)**:
- [x] All battle numbers come from `.tres` data (M05 acceptance criterion)
- [x] Advantage/ambush visible at battle start; return to the same position; beaten enemies stay gone; no double-triggered battles (M06 acceptance criteria)
- [ ] Grit/HP between-battle recovery design finalised with party persistence (GDD §1.1 points to M14/M18; rests already built)
- [ ] Magic, signatures and pair attacks per GDD §1.2–1.3

---

## Open Questions and Follow-Up Work

1. ~~**Rout loot**: should a rout also give the enemy's loot?~~ **Answered 2026-12-03 (Kayed): yes, full loot.** Code change pending.
1b. ~~**Field Retry**: keep the unlimited Retry after a field defeat?~~ **Answered 2026-12-03 (Kayed): no Retry; a loss always rewinds to the start of the week.** Code change pending.
1c. ~~**Ambush arc**: rear-only or any "get hit first"?~~ **Answered 2026-12-03 (Kayed): stays rear-only.** No code change.
2. **Deadly enemies**: is the red "!!" meant to be the only difference?
3. **Fleeing battles / revive**: no Run command and no revive; intended for later or by design?
4. **GDD §1.1 text** still says "Grit starts full each battle for now"; DECISIONS 2026-12-01 (carry + rests) supersedes it — GDD text to be updated at the next revision.

## Version History

| Date | Change |
|---|---|
| 2026-12-02 | Reverse-documented from code at M09 (M05–M09 built). |
| 2026-12-03 | Kayed's decisions: rout = full loot, no field Retry (code changes pending); ambush stays rear-only. |
