# Architecture Review Report
Date: 2026-12-02
Mode: full
Workflow: standard
Engine: Godot 4.7.2 (Compatibility renderer, OpenGL 3.3)
GDDs Reviewed: 5 (+ systems-index)
ADRs Reviewed: 5

Reviewed-Content-Hash: docs/architecture/adr-0001-scene-router-battle-handoff.md dc1ea2f48de4c470c785762c722401a61172df97
Reviewed-Content-Hash: docs/architecture/adr-0002-input-and-pause-ownership.md f67fbd71ff6acc6f401ab57024522da18faa48a7
Reviewed-Content-Hash: docs/architecture/adr-0003-save-schema-and-migrations.md 0fd5abb602c4d9ad233759c565a828a91ae8a8d3
Reviewed-Content-Hash: docs/architecture/adr-0004-calendar-single-time-path.md 5fec9ed9c169fa273b35437a6931f900d9f099ca
Reviewed-Content-Hash: docs/architecture/adr-0005-dungeon-layout-grid-and-placement-ids.md fa84c04b0bae6f84adbbaa78356f67016cf69413
Reviewed-Content-Hash: design/gdd/calendar.md 59bf427dbe468d75336a914302ffadac791af527
Reviewed-Content-Hash: design/gdd/combat.md b84a9415b2de62b7e7193df7cf782e5842e9b5ae
Reviewed-Content-Hash: design/gdd/dungeon-building.md 1419fb29c1a4ded6b530c5e8af0ff89b9c1dcd0a
Reviewed-Content-Hash: design/gdd/inventory-salvage.md 6ad443663950ae0cdde5eb714ac8f625fd8e40f7
Reviewed-Content-Hash: design/gdd/save.md 01b900a06fbe0c32edc5a8da37ed25bad02cf04a
Reviewed-Content-Hash: design/gdd/systems-index.md 2f3ba019d8cb0d18bfde354a42b36a8cfacbb512
Reviewed-Content-Hash: docs/architecture/tr-registry.yaml 99eac5657fd40059ca7627b5cb2f488ccb511b41
Reviewed-Content-Hash: docs/engine-reference/godot/VERSION.md e3e20bcc829fc13b5d88b03572bac1a0cc7ce689
Reviewed-Content-Hash: docs/engine-reference/godot/breaking-changes.md c01fad937ab444eeb872a94549355eeb4f4ee216
Reviewed-Content-Hash: docs/engine-reference/godot/current-best-practices.md f8813a42751708fc57825b3c48db1af3c215ec8f
Reviewed-Content-Hash: docs/engine-reference/godot/deprecated-apis.md 6a1353983e1db0d7bc0cc41a568b039495b5413c
Reviewed-Content-Hash: docs/engine-reference/godot/modules/animation.md ee51f50a46f8c63b771f62fe438947d4d84c59e3
Reviewed-Content-Hash: docs/engine-reference/godot/modules/audio.md c72af247505908a04f84a1dd3e765939efe700bd
Reviewed-Content-Hash: docs/engine-reference/godot/modules/input.md 3406b1b813858898696e510ea0accfcc7df98af8
Reviewed-Content-Hash: docs/engine-reference/godot/modules/navigation.md 7ae18ffbd2c3230cb19d610373225bfba187a472
Reviewed-Content-Hash: docs/engine-reference/godot/modules/networking.md 6606880462a2241014f77feb9610c5611e659ec6
Reviewed-Content-Hash: docs/engine-reference/godot/modules/physics.md 3b6ac8947f3f3e8c9ac9e6e0ff6cac06fdb8d805
Reviewed-Content-Hash: docs/engine-reference/godot/modules/rendering.md 37e29e3eb4e0ca5aba4e8f3600800d0d183890f9
Reviewed-Content-Hash: docs/engine-reference/godot/modules/ui.md 30ad166ab8c4e92c15aa37ed3464483b92b7845b
Reviewed-Content-Hash: project.yaml 87ecb9599f757837906513ecf30636fb4ede37ba
Reviewed-Content-Hash: .claude/docs/technical-preferences.md 405658044f5eea733789e232808d963416897112
Reviewed-Content-Hash: .claude/skills/architecture-review/SKILL.md 8c1dd9d6f27f396e3b769b939de27d780d7c486a
Reviewed-Content-Hash: .claude/skills/architecture-review/references/1-load.md 9a65759ebdbb2cb1f9744775bfed18cb25e76347
Reviewed-Content-Hash: .claude/skills/architecture-review/references/2-extract-requirements.md d08ea0b0e9ab9760b0d8bfe0cd9115f0bc40f8e2
Reviewed-Content-Hash: .claude/skills/architecture-review/references/3-traceability.md bb7b6b65c5e5e5b8869fa692413aa831615dede7
Reviewed-Content-Hash: .claude/skills/architecture-review/references/4-conflicts.md 0d30f8173b23248a32523a365b606dd1ce9642ab
Reviewed-Content-Hash: .claude/skills/architecture-review/references/5-engine.md 9a0de3ccca214e473e9433450462e0c6e57f9de2
Reviewed-Content-Hash: .claude/skills/architecture-review/references/6-document-coverage.md dcce78482ec2ce60048989b6f9d1f797dd0a9a0e
Reviewed-Content-Hash: .claude/skills/architecture-review/references/7-report.md a43e17378df952791974dab5f10d7a98c16156fe
Reviewed-Content-Hash: .claude/skills/architecture-review/references/8-write.md bf6d8946fc7b9e19eda7f65503a5c8f593a0d2b1
Reviewed-Content-Hash: .claude/skills/architecture-review/references/9-handoff.md ade419da14b200ae3bc8d00ed3f2c04707a6275b
Reviewed-Content-Hash: .claude/skills/architecture-review/references/lens-engine.md d7770f2737d185cf51a338aaf550fa01b773fb07

> Run non-interactively (`automation: guided`, `review_mode: lean`, `workflow: standard`, resolved via
> `yaml-helper.sh resolve_config`). Every question the skill would ask was answered with its
> recommended/default option; see **Decisions taken without asking** at the end.
> Freshness check: `RECEIPT: NONE` (no prior report) — full review run; this report carries the first stamps.
> Loaded 5 GDDs, 5 ADRs, engine Godot 4.7.2. N_gdd = 5 (systems-index read whole), N_adr = 5; every ADR
> carries Status, Summary, Engine Compatibility, ADR Dependencies, Decision, GDD Requirements Addressed and
> Performance Implications. `docs/consistency-failures.md` does not exist (no known conflict-prone areas).
>
> **Out of scope (expected, not gaps):** systems 10–25 of `design/gdd/systems-index.md` (Town district M10
> onward) have no GDD yet; cel-shaded rendering (#1) and player controller & camera (#2) are implemented
> without a GDD. None of these is flagged.

---

### Traceability Summary
Total requirements: 59 (combat 13 · calendar 12 · dungeon-building 13 · inventory-salvage 9 · save 12)
✅ Covered (Accepted ADR): 38
🟡 Covered (Proposed ADR): 0
⚠️ Partial: 13
❌ Gaps: 8
❓ Not assessed: 0

| System | ✅ | ⚠️ | ❌ |
|---|---|---|---|
| Combat | 6 | 1 | 6 |
| Calendar | 10 | 2 | 0 |
| Dungeon building | 8 | 4 | 1 |
| Inventory & salvage | 6 | 2 | 1 |
| Save & load | 8 | 4 | 0 |

New TR-IDs registered: 59 (registry bootstrapped; `requirements: []` before). No provisional baseline rows
existed (no `architecture.md`), so no renames.

### Traceability Matrix

| Requirement ID | GDD | Requirement | ADR Coverage | Status |
|---|---|---|---|---|
| TR-combat-001 | combat.md | All battle numbers (combatants, abilities, enemies, encounters, balance) are Resource data (.tres) loaded at runtime; ability data is validated and invalid entries are never offered or charged | — | ❌ Gap |
| TR-combat-002 | combat.md | Battle resolution is deterministic per seed: one seeded RNG per battle drives variance, crits, misses, stun rolls and enemy AI picks; the same seed replays identically, the used seed is reported, and a retry derives a new seed | — | ❌ Gap |
| TR-combat-003 | combat.md | Battle rules (turn queue with speed order and round-1 opening filter, turn-start status ticks, damage, Grit, available actions, victory/defeat) run as pure logic testable without scenes, separate from the battle presentation | — | ❌ Gap |
| TR-combat-004 | combat.md | A field strike or contact starts a battle with an opening and returns Humaid to the saved position and yaw, briefly invulnerable; beaten enemies stay gone; no double-triggered battles | ADR-0001, ADR-0002 | ✅ |
| TR-combat-005 | combat.md | Battle input is scoped to the battle: battle actions never also trigger exploration, and menus own input while open | ADR-0002 | ✅ |
| TR-combat-006 | combat.md | The field freezes before a battle hand-off (Humaid input off, enemy physics off), and enemy contacts while something else owns Humaid are released without starting a battle | ADR-0002 | ✅ |
| TR-combat-007 | combat.md | A battle attempt is transactional: victory commits exactly once (vitals, consumables used, loot via the bag, XP), while defeat or retry writes nothing, so HP, Grit and items roll back together | — | ❌ Gap |
| TR-combat-008 | combat.md | A field defeat routes to the game-over scene with reason defeat, from which the player rewinds to the start of the week | ADR-0001, ADR-0004 | ✅ |
| TR-combat-009 | combat.md | Party, per-member vitals, party level and XP, short rests left and defeated field enemies persist across save/load (party, vitals, progress, delve, world.defeated) and are validated on load | ADR-0003 | ✅ |
| TR-combat-010 | combat.md | A long rest refills vitals, resets short rests and respawns every defeated field enemy, alongside the calendar move that the rest costs | ADR-0004 (time only) | ⚠️ Partial |
| TR-combat-011 | combat.md | Field enemies perceive Humaid by sight range, view cone and a clear world ray, and run a PATROL/ALERT/CHASE/FLEE/GIVE_UP state machine with chase speed below walk speed and stuck detection while fleeing | — | ❌ Gap |
| TR-combat-012 | combat.md | Strike resolution: a swing needs a clear world ray to the enemy and resolves at most one enemy (claim_strike); contact from the rear arc is an ambush; the level gap decides flee, rout or deadly alert | ADR-0001 (opening carried only) | ❌ Gap |
| TR-combat-013 | combat.md | A stored party is valid only as Humaid plus 2 distinct roster ids; a malformed stored party falls back to the default | ADR-0003 | ✅ |
| TR-calendar-001 | calendar.md | Every change of time goes through one calendar path; no system writes the calendar day or slot directly | ADR-0004 | ✅ |
| TR-calendar-002 | calendar.md | On a day change the moon deadline is decided before any gameplay signal; a miss latches, fires moon_missed once, and refuses all time changes and activities until a load or rewind | ADR-0004 | ✅ |
| TR-calendar-003 | calendar.md | A missed moon goes to game over through the single terminal scene transition, which cancels any pending battle hand-off or fade | ADR-0001, ADR-0004 | ✅ |
| TR-calendar-004 | calendar.md | Time changes are broadcast on EventBus in one order (day_advanced, then slot_changed) and listeners (HUD, salvage) react to them; nothing is sent on the day of a miss | ADR-0004 | ✅ |
| TR-calendar-005 | calendar.md | A weekly checkpoint is written to slot 0 at each week start, and on field-scene entry when no usable one exists, only when eligible (no latched or overdue moon, no scene transition) and only after the player is placed | ADR-0004 | ✅ |
| TR-calendar-006 | calendar.md | The rewind point is vetted exactly as a load would apply it (primary, staged, backup), must be from the current chapter and not overdue, and a refused rewind leaves live state untouched | ADR-0004, ADR-0003 | ✅ |
| TR-calendar-007 | calendar.md | Multi-day skips (montages) step one day at a time so the checkpoint lands on the week boundary and the skip stops at a miss | ADR-0004 | ✅ |
| TR-calendar-008 | calendar.md | Activity rules per slot (dungeon, town outdoor/indoor, social, sleep) and the summer-afternoon rule decide can_do and spend, with player-readable refusals | ADR-0004 (interfaces only) | ⚠️ Partial |
| TR-calendar-009 | calendar.md | Chapters are registered ChapterDef resources with a moon day; a save may name only a registered chapter; the moon task is a moon_done_<chapter> flag | ADR-0004, ADR-0003 | ✅ |
| TR-calendar-010 | calendar.md | Calendar state (day, slot, chapter) persists with schema v6 migration; the missed-moon latch and game-over reason are not saved | ADR-0003 | ✅ |
| TR-calendar-011 | calendar.md | The game-over reason (moon or defeat) is handed to the game-over scene once and consumed on arrival | ADR-0004 | ✅ |
| TR-calendar-012 | calendar.md | The calendar test scene is a sandbox: real state and save folder are set aside and restored, checkpoints go to a throwaway folder, and game-over routing is off | ADR-0004 (route_game_over only) | ⚠️ Partial |
| TR-dungeon-001 | dungeon-building.md | A dungeon section is pure data on a 2 m grid (cells, overlays, ladders, rails) and its geometry is built by a code kit, not hand-placed scenes | ADR-0005 | ✅ |
| TR-dungeon-002 | dungeon-building.md | Reachability, the way back and shortcut gains are proved by breadth-first path tests on the layout data | ADR-0005 | ✅ |
| TR-dungeon-003 | dungeon-building.md | Free building at any valid spot: ladder, bridge and room-door validity rules, and spot selection that snaps a ghost to the best spot in front of Humaid | ADR-0005 | ✅ |
| TR-dungeon-004 | dungeon-building.md | Player-built structures are saved forever as canonical placement ids per section in world.built; saved ids are untrusted and validated against the layout before any geometry is built | ADR-0005, ADR-0003 | ✅ |
| TR-dungeon-005 | dungeon-building.md | Legacy fixed-site build ids from the first M08 build migrate to placements, with the unplaceable rest spot refunded (save v9) | ADR-0005, ADR-0003 | ✅ |
| TR-dungeon-006 | dungeon-building.md | Building is transactional: confirm rechecks blueprint, room limit, occupancy, pose and hand-offs; payment is all or nothing; materials are refunded if the layout refuses after payment | ADR-0005 | ✅ |
| TR-dungeon-007 | dungeon-building.md | Build mode is a modal: it opens only in free control, pauses the tree, takes the menu input mode, never opens over another modal, and Esc, B or pause close it | ADR-0002 | ✅ |
| TR-dungeon-008 | dungeon-building.md | Ladder climbs and room-door fades take Humaid through a single travel owner; hand-offs supersede travel; pause, enemy contacts and the fall guard are off while it is held | ADR-0002 | ✅ |
| TR-dungeon-009 | dungeon-building.md | Built rooms are pocket rooms placed far outside the map, entered by a fade through a wall door, one room of each kind per section and one door per wall face, so no enemy can follow | ADR-0005 (door ids, occupancy) | ⚠️ Partial |
| TR-dungeon-010 | dungeon-building.md | Fall guard: below -12 m Humaid returns, without damage, to the last safe pose, verified by ray and capsule queries for real ground and room for his capsule | ADR-0002 (off while busy), ADR-0005 (APIs listed) | ⚠️ Partial |
| TR-dungeon-011 | dungeon-building.md | Static collision (merged box slabs, stair ramp colliders, rails) and the fall guard's physics queries behave the same under whichever 3D physics engine the project runs | ADR-0005 (verification open) | ⚠️ Partial |
| TR-dungeon-012 | dungeon-building.md | Learned blueprints, lost-people states, daily room uses and one-time chests persist as GameState flags under fixed naming (blueprint_<kind>, person_<id>, <room>:<section>) | ADR-0003 (flags are free-form JSON) | ⚠️ Partial |
| TR-dungeon-013 | dungeon-building.md | A section with every room built stays within the render budget on the GTX 980 target (Compatibility renderer, 60 fps) | — (ADR-0005 risk: unmeasured) | ❌ Gap |
| TR-inventory-001 | inventory-salvage.md | Items are registered ItemDef resources loaded by id from data/items; an id without a definition is not an item anywhere (bag, storage, saves) | ADR-0003 (validates against registry) | ⚠️ Partial |
| TR-inventory-002 | inventory-salvage.md | One bag everywhere: inventory maps item id to count, capped per item stack (99 materials, 9 date cakes), holding only registered items | ADR-0003 | ✅ |
| TR-inventory-003 | inventory-salvage.md | One-time rewards never vanish: what does not fit in the bag goes to the storeroom and the message says so; salvage leftovers stay behind and are lost | ADR-0003 (migration policy only) | ⚠️ Partial |
| TR-inventory-004 | inventory-salvage.md | The storeroom stash persists (storage, save v8) with no stack cap | ADR-0003 | ✅ |
| TR-inventory-005 | inventory-salvage.md | Salvage piles refill each in-game week: the week taken is saved per scene and node, and a saved week later than the saved day's week is rejected | ADR-0003, ADR-0004 | ✅ |
| TR-inventory-006 | inventory-salvage.md | Salvage piles refresh idempotently on ready, on day_advanced and on state_loaded, so an open section updates when the week turns or a save loads | ADR-0004, ADR-0003 | ✅ |
| TR-inventory-007 | inventory-salvage.md | Field battles take consumables from the bag, snapshot them at each attempt's start, and measure consumption from that snapshot, never the live bag | — | ❌ Gap |
| TR-inventory-008 | inventory-salvage.md | The bag screen opens only in explore mode with the tree unpaused, no scene fade, and the owning scene's can_open predicate; while open it holds a pause token and the menu input mode and restores mouse capture correctly | ADR-0002 | ✅ |
| TR-inventory-009 | inventory-salvage.md | The v9 to v10 migration drops unknown items and caps stacks, moving the excess to the storeroom so nothing is lost | ADR-0003 | ✅ |
| TR-save-001 | save.md | A save is a versioned JSON envelope (schema_version, game_version, saved_at, state); the version lives only on the envelope | ADR-0003 | ✅ |
| TR-save-002 | save.md | Version detection is strict: unknown shapes are refused and never treated as legacy, and saves from a newer version are refused | ADR-0003 | ✅ |
| TR-save-003 | save.md | Migrations step one version at a time to CURRENT on a deep copy, only add or convert, and preserve unknown fields | ADR-0003 | ✅ |
| TR-save-004 | save.md | Every decode is sanitised (bounded depth 32, safe-range ints, finite floats, text keys) and validated before it replaces live state; load, peek and list_slots share one decode | ADR-0003 | ✅ |
| TR-save-005 | save.md | Writes are crash-safe: staging file, verify by re-reading, rotate a valid primary to .bak, promote; load falls back primary, newest staging, .bak and reports a recovery | ADR-0003 | ✅ |
| TR-save-006 | save.md | Any new GameState key requires a CURRENT bump, a migration step, validation and defaults, and a migration test | ADR-0003 | ✅ |
| TR-save-007 | save.md | All persistent game state lives in one GameState.data dictionary, one top-level key per system | ADR-0003 | ✅ |
| TR-save-008 | save.md | EventBus.before_save lets scenes write runtime state (player scene, position, yaw) before a save; EventBus.state_loaded fires only after a validated swap | ADR-0003 (state_loaded only) | ⚠️ Partial |
| TR-save-009 | save.md | Player saves happen only at safe spots into slot 1; slot 0 is reserved for the weekly checkpoint; a section has no save point until a safe room is built | ADR-0004 (slot 0 only) | ⚠️ Partial |
| TR-save-010 | save.md | A load is refused during a scene transition; after a load the game resumes at the saved field scene and position, or falls back to town when the place is unusable | ADR-0001, ADR-0002 | ✅ |
| TR-save-011 | save.md | Each player save publishes a 320x180 thumbnail atomically and removes a stale thumbnail when none is given | ADR-0003 (APIs listed, no decision) | ⚠️ Partial |
| TR-save-012 | save.md | Saving survives real Windows file locks (antivirus, OneDrive) during rename and remove on the target platform | ADR-0003 (verification pending) | ⚠️ Partial |

### Coverage Gaps (no ADR exists)

❌ TR-combat-001: combat.md → Combat → battle numbers are validated `.tres` Resource data
   Suggested ADR: "/architecture-decision data-resources-and-registries" (cross-cutting: also items TR-inventory-001, buildables, chapters)
   Domain: Core / Data · Engine Risk: LOW

❌ TR-combat-002: combat.md → Combat → deterministic seeded battle RNG, replay, retry seed
❌ TR-combat-003: combat.md → Combat → battle rules as pure logic separate from presentation
   Suggested ADR: "/architecture-decision battle-engine-pure-logic-and-seeded-rng"
   Domain: Gameplay / Core · Engine Risk: LOW (`RandomNumberGenerator` seeding is long-standing)

❌ TR-combat-007: combat.md → Combat → battle attempt is transactional (commit once / roll back)
❌ TR-inventory-007: inventory-salvage.md → Inventory → consumables snapshot at attempt start
   Suggested ADR: "/architecture-decision battle-attempt-commit-and-rollback" (should also state the runtime
   reward-overflow policy, closing TR-inventory-003)
   Domain: State management · Engine Risk: LOW

❌ TR-combat-011: combat.md → Combat → field enemy perception (cone, range, world ray) and state machine
❌ TR-combat-012: combat.md → Combat → strike resolution (world ray, one enemy per swing, rear-arc ambush, level gap)
   Suggested ADR: "/architecture-decision field-enemy-perception-and-strike"
   Domain: AI / Physics · Engine Risk: MEDIUM (physics ray queries; 3D physics engine not pinned — see Engine findings)

❌ TR-dungeon-013: dungeon-building.md → Dungeon → section with every room built fits the GTX 980 render budget
   Suggested ADR: "/architecture-decision dungeon-render-budget-and-pocket-rooms" (or a project performance-budget ADR)
   Domain: Rendering / Performance · Engine Risk: MEDIUM (Compatibility renderer per-object light limits — unverified in the reference)

**Partial coverage (⚠️) and the amendment that would close each:**

| TR-ID | What is missing | Suggested fix |
|---|---|---|
| TR-combat-010 | Long rest = `PartyVitals.long_rest()` + `WorldState.respawn_all()` + a separate Calendar move, called in sequence by callers (safe-spot menu, climb-out); no ADR owns the pairing or its order | Amend ADR-0004 (or a rest ADR) with one entry point for "long rest + time cost" |
| TR-calendar-008 | Slot/activity table and summer rule are hard-coded in `CalendarRules`; coding standard wants gameplay values data-driven | Note in ADR-0004 or the data-resources ADR |
| TR-calendar-012 | Sandbox relies on an overridable `SaveService.save_dir`, not in ADR-0003's interfaces | Add `save_dir` override to ADR-0003 Key Interfaces |
| TR-dungeon-009 | Pocket rooms live in the same scene far off-map (`400 + 40·slot`); spatial isolation and its render/physics cost are not decided anywhere | Cover in the render-budget ADR above |
| TR-dungeon-010 | Fall guard's ray + capsule queries listed in ADR-0005 APIs/verification only; no decision | Amend ADR-0005 or the field-enemy/physics ADR |
| TR-dungeon-011 | ADR-0005 Verification Required (1) still open: which 3D physics engine runs | Pin the engine (see Engine findings) and close the item |
| TR-dungeon-012 | `flags` is a free-form JSON bag shared by blueprints, people, daily rooms, chests, moon tasks; naming and ownership of flag namespaces are undecided | Amend ADR-0003 with a flag-namespace convention (owner per prefix) |
| TR-inventory-001 | ADR-0003 validates items against the `Items` registry, but no ADR decides the item registry itself | Data-resources ADR above |
| TR-inventory-003 | ADR-0003 Decision 7 covers migrations only; the runtime rule "one-time rewards never vanish, salvage leftovers are lost" is not in an ADR | Battle-attempt ADR above, or amend ADR-0003 |
| TR-save-008 | `EventBus.before_save` (scenes write player position) is not in ADR-0003 | Amend ADR-0003 Decision 4 / Key Interfaces |
| TR-save-009 | Slot allocation (0 = checkpoint, 1 = player) and "save only at safe spots" are not in ADR-0003; `SaveService.save()` itself does not refuse during a transition (save.md, Not handled) while load and `autosave` do | Amend ADR-0003 with slot ownership and the transition guard |
| TR-save-011 | Thumbnail publish/removal is in the GDD, not decided in ADR-0003 | Minor; amend ADR-0003 Decision 8 |
| TR-save-012 | Windows file-lock behaviour: ADR-0003 verification pending (M04 review #11) | Manual check on Kayed's PC; record the result in ADR-0003 |

### Cross-ADR Conflicts

No blocking (🔴) conflicts. Two non-blocking findings:

**Finding: ADR-0001 vs ADR-0003 — undeclared dependency edges (Dependency)**
- ADR-0001 declares `Depends On: None`, yet its Decision 2 writes `world.defeated` via `WorldState.mark_defeated`
  and Decision 5 (`resume_saved`) reads `GameState.data["player"]` — both shapes are owned by ADR-0003.
- ADR-0003 declares `Depends On: None`, yet its Ordering Note says load and rewind use ADR-0001's
  `is_transitioning()` / `resume_saved()`.
- Impact: the dependency graph reads 0001 and 0003 as independent foundations. Declaring both edges as written
  would make a 0001 ↔ 0003 cycle.
- Resolution options:
  1. (Recommended) ADR-0001 declares `Depends On: ADR-0003` (it consumes save data). ADR-0003 stays dependency-free
     and its Ordering Note says the transition guard on load belongs to the callers (pause menu under ADR-0002,
     rewind under ADR-0004).
  2. Treat both as one Foundation pair and note it in both Ordering Notes (keeps the graph acyclic by declaring neither).

**Finding: ADR-0003/save.md vs ADR-0004 — two owners of post-load navigation (Integration, low)**
- save.md §6: after any load, field scenes listening to `state_loaded` call `SceneRouter.resume_saved()`.
- ADR-0004 Decision 6: `rewind()` loads slot 0 and then calls `resume_saved()` itself.
- Impact today: none (rewind runs from the game-over scene, which does not listen). If rewind is ever offered from a
  field scene, the second call returns `&"busy"` — harmless, but ownership is unstated.
- Resolution: state in ADR-0004 (or ADR-0001) that exactly one party navigates after a load — the caller of
  `load`, or the `state_loaded` listener, not both.

**Stale cross-references (documentary, no conflict):**
- ADR-0001 GDD Requirements row "GDD §5 Calendar (no studio GDD yet)" — `design/gdd/calendar.md` now exists.
- ADR-0003 Dependencies: "related ADR-0004 and ADR-0005 are being written in parallel" — both are Accepted.
- ADR-0001's GDD table does not list `design/gdd/save.md` (load refusal during fades, `resume_saved` fallback),
  which it covers (TR-save-010).

### ADR Dependency Order

From `bash .claude/scripts/adr-dep-graph.sh` (EDGES: 0002→0001, 0004→0001, 0004→0003, 0005→0003; no
`NO_DEPS_SECTION`, no `UNFILLED_DEPS`, no `CYCLE`):

Foundation (no dependencies):
  1. ADR-0001: SceneRouter owns one transition at a time and pairs battles with return points by token
     *(declares none; actually consumes ADR-0003 data — see finding above)*
  2. ADR-0003: Save schema, versioned envelope and stepwise migrations
Depends on Foundation:
  3. ADR-0002: Input and pause ownership (requires ADR-0001)
  4. ADR-0004: Calendar single time path (requires ADR-0001, ADR-0003)
  5. ADR-0005: Dungeon layout grid and placement ids (requires ADR-0003)

All depended-on ADRs are Accepted; no unresolved dependencies, no cycles. Note: ADR-0005 also relies on
ADR-0002 (travel owner, build-mode modal — TR-dungeon-007/008) without declaring it.

### GDD Revision Flags

None — no HIGH-risk engine finding; all GDD assumptions are consistent with verified engine behaviour and the
accepted ADRs. (Systems-index not changed.)

Design-side observations (not revision flags; for Kayed, already listed as open questions in the GDDs):
combat.md Open Question 4 notes the old GDD §1.1 text "Grit starts full each battle" is superseded by
DECISIONS 2026-12-01; save.md Tuning Knobs notes the new-game short-rest count and starter cakes are literals,
not data.

### Engine Compatibility Issues

### Engine Audit Results
Engine: Godot 4.7.2
ADRs with Engine Compatibility section: 5 / 5

Deprecated API References: none (grep of all ADRs for every API in `deprecated-apis.md`: no hits).

Stale Version References: none — all five ADRs name Godot 4.7.2.

Post-Cutoff API Conflicts: none. Every ADR records `Post-Cutoff APIs Used: None`. ADR-0003 relies on the 4.4
change that `FileAccess.store_string()` returns `bool` — confirmed in `breaking-changes.md` (4.3 → 4.4).
ADR-0001 consulted `modules/animation.md` for Tween notes; it uses no 4.7 Tween addition (`tween_await`).

### Engine Specialist Findings

1. **3D physics engine is not pinned — MEDIUM.** `project.godot` has no `physics/3d/physics_engine` entry, while
   `project.yaml` says `physics: Godot Physics 3D` and ADR-0005 leaves "which engine is active" as open
   Verification Required (1). `breaking-changes.md` (4.5 → 4.6): Jolt became the default for new projects,
   "existing projects keep their setting"; what an *unset* key resolves to in a project upgraded to 4.7 is
   **unverified** in the reference. Affects TR-dungeon-010/011, TR-combat-011/012 (ray and capsule queries,
   merged box colliders, ramp colliders). Recommendation: set the key explicitly to the engine the tests pass
   under and record it in ADR-0005 (and correct `project.yaml` if needed). Source: `breaking-changes.md`,
   `deprecated-apis.md` (Patterns: "GodotPhysics3D for new projects → Jolt").
2. **Physics interpolation is on but no ADR records the teleport rule — LOW.** `project.godot` sets
   `common/physics_interpolation=true`; 3D interpolation was re-architected in 4.5 (`breaking-changes.md`).
   Code already calls `reset_physics_interpolation` in `ladder_climb.gd`, `pocket_room.gd`, `dungeon_field.gd`,
   `courtyard_test.gd`, but no ADR makes it a rule for every teleport (battle return, fall guard, pocket rooms,
   load resume). Recommend adding it to ADR-0002's travel-owner guidelines or ADR-0005.
3. **4.7 input device IDs — confirmed no impact.** ADR-0002 uses `is_action_pressed` and mouse mode only; no
   `event.device == 0` comparisons in `scripts/` (4.7 change, `breaking-changes.md` Input row).
4. **4.7 typed-return overrides — confirmed no ADR exposure.** GDScript-breaking change applies to code, which
   the gate (`tools/check.sh`) compiles on 4.7.2; no ADR prescribes an override pattern that conflicts.
5. **Pocket rooms and lights in the Compatibility renderer — unverified.** ADR-0005 builds rooms with
   `OmniLight3D` in the same scene far off-map. Compatibility-renderer per-object light limits and draw cost
   are not covered by `modules/rendering.md` (unverified); this is the open render-budget gap TR-dungeon-013.
6. Godot anti-pattern sweep (lens): no `RigidBody` driven by position, router owns all scene changes,
   `PauseLock` is the only writer of `SceneTree.paused` (grep confirms), tokens instead of stacks popped by
   position, layouts as pure `RefCounted` data, merged slabs instead of per-piece nodes. `GameState` as the single
   state autoload is intentional (ADR-0003). No further findings.

### Architecture Document Coverage

Architecture document coverage: **NOT ASSESSED — no `docs/architecture/architecture.md`.** Phase 6 could not run;
system-layer coverage, data-flow coverage and orphaned architecture were not checked. At `workflow: standard`
the architecture document is part of the expected scope ("architecture doc + critical ADRs"). Run
`/create-architecture` to author it from the 59 registered TR-IDs.

---

### Verdict: CONCERNS

- 8 gaps and 13 partial rows, all in Feature-layer systems or cross-cutting conventions; no Foundation/Core-layer
  requirement (save, scene flow, input/pause, calendar) is uncovered, and no blocking cross-ADR conflict exists,
  so this is not FAIL.
- Every covered row rests on an Accepted ADR (no 🟡).
- Phase 6 is a named **NOT ASSESSED** line item (no `architecture.md`); with gaps present the overall verdict is
  CONCERNS (NOT ASSESSED ranks below CONCERNS), and it could not be PASS even with zero gaps until Phase 6 runs.

### Blocking Issues (must resolve before PASS)
None blocking (verdict is not FAIL). To reach PASS: close the 8 gaps, write `docs/architecture/architecture.md`,
and pin the 3D physics engine.

### Required ADRs
Prioritised, most foundational first:
1. `data-resources-and-registries` — TR-combat-001, TR-inventory-001 (cross-cutting; every system's data)
2. `battle-attempt-commit-and-rollback` — TR-combat-007, TR-inventory-007, TR-inventory-003
3. `battle-engine-pure-logic-and-seeded-rng` — TR-combat-002, TR-combat-003
4. `field-enemy-perception-and-strike` — TR-combat-011, TR-combat-012 (after the physics engine is pinned)
5. `dungeon-render-budget-and-pocket-rooms` — TR-dungeon-013, TR-dungeon-009 (needs the GTX 980 measurement)

**ADR amendments recommended (not made — this review edits no ADR):**
- ADR-0001: declare `Depends On: ADR-0003`; refresh the stale "no studio GDD yet" row; add save.md rows.
- ADR-0003: add `before_save`, `save_dir` override, slot ownership (0/1), save-during-transition guard, a
  flag-namespace convention, thumbnail rule; refresh the "written in parallel" note; record the Windows file-lock result.
- ADR-0004: state who navigates after a rewind load; optionally own "long rest + time cost" as one entry point.
- ADR-0005: record the pinned physics engine (close Verification Required 1); add the fall-guard decision and
  the teleport/interpolation-reset rule; declare its reliance on ADR-0002.

**GDD changes suggested (not made):** none required by this review. The GDDs' own open questions stand.

### Decisions taken without asking (guided, non-interactive)
- Phase 1a: no prior report → full review (no choice offered).
- Phase 2: no ambiguous matches (registry was empty) → every requirement got a new ID; nothing deprecated.
- Phase 5b: no revision flags → systems-index left unchanged.
- Phase 8: option [A] (recommended) — wrote the report, `docs/architecture/requirements-traceability.md` and
  `docs/architecture/tr-registry.yaml` (registry: example comment block removed per its own note, `version` 1 → 2,
  `last_updated` set). `docs/consistency-failures.md` does not exist and no 🔴 conflict was found, so nothing appended.
- Phase 9: closing question not asked; next-step options are listed below.

### Handoff
Immediate actions (top 3 ADRs): data-resources-and-registries; battle-attempt-commit-and-rollback;
battle-engine-pure-logic-and-seeded-rng. Also `/create-architecture` for Phase 6.

Pre-gate checklist:
- ❌ `tests/unit/` and `tests/integration/` — tests live under `tests/{logic,battle,dungeon,autoload,main,...}`
  (`engine.test_root: tests` in `project.yaml`); the studio's unit/integration split is absent → `/test-setup` or
  record the override.
- ❌ `.github/workflows/tests.yml` — the project's gate is `bash tools/check.sh`; no CI workflow → `/test-setup`.
- ❌ `design/accessibility-requirements.md` → `/ux-design` (accessibility mode).
- ❌ `design/ux/interaction-patterns.md` → `/ux-design`.
`/gate-check` is not offered while these are ❌.

Re-run `/architecture-review` after each new ADR is written to verify coverage improves.
