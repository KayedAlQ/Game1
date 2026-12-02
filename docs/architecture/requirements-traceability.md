# Architecture Traceability Index
Last Updated: 2026-12-02
Engine: Godot 4.7.2 (Compatibility renderer, OpenGL 3.3)
Source review: `docs/architecture/architecture-review-2026-12-02.md`
TR-IDs: `docs/architecture/tr-registry.yaml` (stable; never renumbered)

## Coverage Summary
- Total requirements: 59 (5 GDDs: combat 13, calendar 12, dungeon-building 13, inventory-salvage 9, save 12)
- Covered (✅, Accepted ADR): 38 (64%)
- Partial (⚠️): 13
- Gaps (❌): 8
- Covered by Proposed ADRs (🟡): 0 (all five ADRs are Accepted)

Systems 10–25 in `design/gdd/systems-index.md` (town district M10 onward) have no GDD yet and are out of scope,
as are cel-shaded rendering and the player controller/camera (implemented, no GDD).

## Full Matrix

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

## Known Gaps

| TR-ID(s) | Gap | Suggested ADR | Layer | Engine Risk |
|---|---|---|---|---|
| TR-combat-001, TR-inventory-001 (partial) | Data-driven definitions: `.tres` Resources for combatants, abilities, enemies, encounters, balance, items, buildables, chapters; load-by-id registries; validation on load | `/architecture-decision data-resources-and-registries` | Foundation (cross-cutting) | LOW |
| TR-combat-002, TR-combat-003 | Battle engine as pure seeded logic separate from presentation; determinism and replay contract | `/architecture-decision battle-engine-pure-logic-and-seeded-rng` | Feature | LOW |
| TR-combat-007, TR-inventory-007, TR-inventory-003 (partial) | Battle attempt transaction: start snapshot, commit once on victory, roll back on defeat/retry; reward overflow policy | `/architecture-decision battle-attempt-commit-and-rollback` | Feature | LOW |
| TR-combat-011, TR-combat-012 | Field enemy perception and strike resolution (world-ray queries, state machine, one-swing claim) | `/architecture-decision field-enemy-perception-and-strike` | Feature | MEDIUM (physics queries, engine unpinned) |
| TR-dungeon-013, TR-dungeon-009 (partial) | Render budget with all rooms built; pocket rooms far off-map in the same scene | `/architecture-decision dungeon-render-budget-and-pocket-rooms` | Feature | MEDIUM (Compatibility renderer light/draw limits unverified) |

Partial rows (⚠️) and the ADR amendments that would close them are listed in the review report.

## Superseded Requirements

None. This is the first registry bootstrap; no GDD has changed since the ADRs were written.
