# The Echoes Beneath — Master Architecture

## Document Status

- **Version**: 1
- **Last Updated**: 2026-12-03
- **Kind**: Reverse-documented (brownfield). The architecture already exists in code through milestone
  M09; this document describes it **as built**. Parts that do not exist yet are marked **Planned (Mxx)**
  with the milestone from `docs/MASTER_PLAN.md` §11.
- **Engine**: Godot 4.7.2, GDScript (typed), Compatibility renderer (OpenGL 3.3), target GTX 980 at 1080p/60
- **GDDs Covered**: `design/gdd/combat.md`, `design/gdd/calendar.md`, `design/gdd/dungeon-building.md`,
  `design/gdd/inventory-salvage.md`, `design/gdd/save.md`, `design/gdd/systems-index.md`
  (concept source: `docs/design/GDD.md` + `docs/MASTER_PLAN.md` §1–§4; there is no `design/gdd/game-concept.md`)
- **ADRs Referenced**: ADR-0001 (scene router), ADR-0002 (input & pause ownership), ADR-0003 (save schema &
  migrations), ADR-0004 (calendar single time path), ADR-0005 (dungeon layout grid & placement ids) — all Accepted
- **Inputs read**: `scripts/**`, `project.godot`, `project.yaml`, `data/**`, `tools/check.sh`,
  `docs/architecture/control-manifest.md`, `docs/architecture/architecture-review-2026-12-02.md`,
  `docs/architecture/tr-registry.yaml`, `docs/engine-reference/godot/**`
- **Run settings**: `automation: guided`, `review_mode: lean`, `workflow: standard`, `docs.density: balanced`
- **TD-ARCHITECTURE**: 2026-12-03 — skipped — lean mode
- **LP-FEASIBILITY**: 2026-12-03 — skipped — lean mode

Kayed's decisions in `docs/design/DECISIONS.md` override this document. Where this document and an Accepted
ADR disagree, the ADR wins until it is amended.

---

## 1. Engine Knowledge Gap Summary

Engine: Godot 4.7.2. Model training covers roughly Godot 4.3; 4.4 is thin, and 4.5, 4.6 and 4.7 are
post-cutoff (all HIGH risk per `docs/engine-reference/godot/VERSION.md`). `Installed at pin time` in that
file is still `NOT DETERMINED`; the gate (`tools/check.sh`) is what proves the code compiles on 4.7.2.

### HIGH-risk domains this game touches

| Domain | Post-cutoff change that matters here | Where it lands in this project | Source |
|---|---|---|---|
| Physics (3D) | Jolt became the default 3D engine for **new** projects in 4.6; "existing projects keep their setting". 4.7 flips the Jolt `WorldBoundaryShape3D` `plane.d` sign and changes `SoftBody3D` mass. | `project.godot` has **no** `physics/3d/physics_engine` key (= `DEFAULT`); `project.yaml` says `Godot Physics 3D`. Which engine `DEFAULT` resolves to on this 4.7.2 project is **NOT SOURCEABLE** from the engine reference. Affects merged `StaticBody3D` slabs, stair ramps, fall-guard ray/capsule queries, field-enemy sight rays, strike hit checks. No `WorldBoundaryShape3D` or `SoftBody3D` is used. | `breaking-changes.md` (4.5→4.6, 4.6→4.7), `modules/physics.md` |
| Physics interpolation | 3D physics interpolation was re-architected (RenderingServer → SceneTree) in 4.5; API unchanged. | `common/physics_interpolation=true`. Every teleport (battle return, load resume, fall guard, ladder, pocket-room door) must call `reset_physics_interpolation()`; done in code, not yet an ADR rule. | `breaking-changes.md` (4.4→4.5) |
| GDScript | 4.7: a typed-method override inherits the return type and needs an explicit `return`; packed-array element writes no longer call the property setter. 4.5: variadic args, `@abstract`. | Applies to all code (e.g. `DungeonField._build_world()` / `safe_spot_position()` overrides, `PocketRoom._furnish()`). Enforced by the gate compiling on 4.7.2. | `breaking-changes.md` (4.6→4.7), `current-best-practices.md` |
| Input | 4.7: mouse/keyboard events report `InputEvent.DEVICE_ID_MOUSE` / `DEVICE_ID_KEYBOARD`, not `0`. 4.5: SDL3 gamepad driver. | No `event.device == 0` comparisons in `scripts/` (review 2026-12-02). The input map stores keys with `device: 16`, mouse with `device: 32`, and the `move_*`/`run`/`interact`/`cam_*` joypad events with `device: 0` (the `ui_*` joypad events use `-1`). The numeric values of the 4.7 device-ID constants are **NOT SOURCEABLE** from the reference; see OQ-09. | `breaking-changes.md` (Input row), `modules/input.md` |
| UI / focus | 4.6 dual focus: mouse hover focus is separate from keyboard/gamepad focus; `grab_focus()` sets keyboard/gamepad focus only. | All menus (`PauseMenu`, `SafeSpotMenu`, `InventoryScreen`, `PartyMenu`, `game_over`, battle command menu) are keyboard/gamepad-first and call `grab_focus()`. | `modules/ui.md`, `modules/input.md` |
| Rendering | 4.6 glow before tonemapping; 4.5 Shader Baker, SMAA; 4.7 `CanvasItem` lines lose their AA feather. | Compatibility renderer. Whether Shader Baker applies to the Compatibility renderer, and the Compatibility renderer's per-object light limits, are **NOT SOURCEABLE** from `modules/rendering.md`. `CalendarHud` draws the moon with `draw_circle`/`draw_colored_polygon` (no lines). | `modules/rendering.md` |
| Project defaults | 4.7 new-project stretch defaults `canvas_items` / `expand`. | Set explicitly in `project.godot`, so unaffected by defaults. | `breaking-changes.md` (Project row) |

### MEDIUM / LOW-risk domains

- **Core (file, JSON, Resource, Tween, signals)** — LOW. 4.4 made `FileAccess.store_*` return `bool`;
  `SaveService._write_text` checks it (ADR-0003). `duplicate_deep()` (4.5) exists; no code relies on
  `duplicate()` for nested resources.
- **Animation** — LOW today (grey-box; `Tween` only). Becomes HIGH at **Planned (M36)** when the shared rig,
  IK (`SkeletonModifier3D`, restored 4.6) and `LookAtModifier3D.relative` default change (4.7) arrive.
- **Audio** — not used yet. **Planned (M40)**: 4.7 `area_mask` default `0` on `AudioStreamPlayer3D`.
- **Navigation** — not used (field enemies steer directly, no `NavigationAgent3D`). LOW.
- **Networking** — not used; module not loaded for this document.

---

## 2. Technical Requirements Baseline

Extracted from 5 GDDs | 59 total requirements | 59 registered, 0 provisional
(TR registry: read, 59 entries, `docs/architecture/tr-registry.yaml` v2)

The full per-requirement table with ADR coverage is the traceability matrix in
`docs/architecture/architecture-review-2026-12-02.md` (and `requirements-traceability.md`). This run added no
new requirement: every GDD requirement found in the scanned sections matched an `active` registry entry.

| System | TR-IDs | Count | Covered | Partial | Gap |
|---|---|---|---|---|---|
| Combat (`combat.md`) | TR-combat-001…013 | 13 | 6 | 1 | 6 |
| Calendar (`calendar.md`) | TR-calendar-001…012 | 12 | 10 | 2 | 0 |
| Dungeon building (`dungeon-building.md`) | TR-dungeon-001…013 | 13 | 8 | 4 | 1 |
| Inventory & salvage (`inventory-salvage.md`) | TR-inventory-001…009 | 9 | 6 | 2 | 1 |
| Save & load (`save.md`) | TR-save-001…012 | 12 | 8 | 4 | 0 |
| **Total** | | **59** | **38** | **13** | **8** |

Systems 1 (cel-shaded rendering), 2 (player controller & camera), 3 (scene flow) and 4 (input & pause) have
no GDD; 3 and 4 are specified by ADR-0001/0002, 1 and 2 only by code and `docs/MASTER_PLAN.md` §5.1.
Systems 10–25 have no GDD yet (written at the start of each milestone).

---

## 3. System Layer Map

```
┌──────────────────────────────────────────────────────────────────────────────────────┐
│ PRESENTATION   boot · game_over · CalendarHud · PauseMenu · SafeSpotMenu ·            │
│                InventoryScreen · PartyMenu · BattleController (view half) ·          │
│                FloatingText · DebugOverlay · ToonMaterial look                        │
│                Planned: Dialogue & cutscenes (M23) · UI pass (M25) · Audio (M40)      │
├──────────────────────────────────────────────────────────────────────────────────────┤
│ FEATURE        Combat: BattleEngine/TurnQueue/DamageCalc/BattleAI · EncounterRules ·  │
│                LevelGap · Party · PartyVitals · Progress · FieldEnemy                 │
│                Dungeon: DungeonLayout · DungeonKit · DungeonStructures ·              │
│                DungeonField · BuildMode · BuildRules · Blueprints · People ·          │
│                PocketRoom family · LadderClimb · SafeSpot · Buildable · WorldState    │
│                Inventory: Inventory · Items · Storage · SalvageNode                   │
│                Planned: Town (M10) · Falaj (M11) · Residents/seal (M12) ·             │
│                Majlis & bonds (M13) · Magic & Echo (M15) · Signatures (M16–17) ·      │
│                Roster & XP (M18) · Surges (M19) · Crafting (M20) · Mentors (M21) ·    │
│                Bond tiers (M22) · Economy (M24)                                       │
├──────────────────────────────────────────────────────────────────────────────────────┤
│ CORE           Calendar (+CalendarRules, Chapters) · HumaidController + Locomotion ·  │
│                CameraRig · Interactable                                               │
├──────────────────────────────────────────────────────────────────────────────────────┤
│ FOUNDATION     EventBus · GameState + StateSchema · SaveService + SaveMigrations ·    │
│                SceneRouter · InputMode · PauseLock · InputHints ·                     │
│                Data definitions (scripts/data/*Def + data/**/*.tres) · FrameStats      │
├──────────────────────────────────────────────────────────────────────────────────────┤
│ PLATFORM       Godot 4.7.2 · Compatibility renderer (OpenGL 3.3) · 3D physics engine  │
│                (UNPINNED: DEFAULT) · Windows target / Linux cloud (Xvfb + Mesa) ·     │
│                GUT 9.7.1 (tests only)                                                 │
└──────────────────────────────────────────────────────────────────────────────────────┘
```

Dependencies point **downwards only**. A Feature module may call Core and Foundation; Foundation never calls
upward. The one sanctioned upward channel is signals on `EventBus` (Foundation declares them; Feature and
Presentation emit or listen).

| # | System (systems-index) | Layer | Status | Code | Spec |
|---|---|---|---|---|---|
| 1 | Cel-shaded rendering | Foundation (look) / Presentation (use) | Implemented | `scripts/components/toon_material.gd`, `assets/shaders/` | MASTER_PLAN §5.1 |
| 2 | Player controller & camera | Core | Implemented | `scripts/player/`, `scripts/logic/locomotion.gd`, `scripts/components/interactable.gd` | — (no GDD) |
| 3 | Scene flow & hand-offs | Foundation | Implemented | `scripts/autoload/scene_router.gd` | ADR-0001 |
| 4 | Input & pause ownership | Foundation | Implemented | `scripts/autoload/input_mode.gd`, `scripts/logic/pause_lock.gd`, `scripts/autoload/input_hints.gd` | ADR-0002 |
| 5 | Save & load | Foundation | Implemented | `scripts/autoload/game_state.gd`, `save_service.gd`, `scripts/logic/state_schema.gd`, `save_migrations.gd` | save.md, ADR-0003 |
| 6 | Combat, encounters & party | Feature (+ Presentation for `BattleController`) | Implemented | `scripts/logic/battle/`, `scripts/battle/`, `scripts/dungeon/field_enemy.gd`, `scripts/logic/{party,party_vitals,progress,encounter_rules,level_gap}.gd` | combat.md |
| 7 | Calendar & time | Core | Implemented | `scripts/autoload/calendar.gd`, `scripts/logic/{calendar_rules,chapters}.gd` | calendar.md, ADR-0004 |
| 8 | Dungeon exploration & building | Feature | Implemented | `scripts/dungeon/`, `scripts/logic/{dungeon_layout,build_rules,blueprints,people,world_state}.gd`, `scripts/components/buildable.gd` | dungeon-building.md, ADR-0005 |
| 9 | Materials, inventory & salvage | Feature | Implemented | `scripts/logic/{inventory,items,storage}.gd`, `scripts/dungeon/salvage_node.gd`, `scripts/ui/inventory_screen.gd` | inventory-salvage.md |
| 10 | Town district & plots | Feature | Planned (M10) | stand-in: `scenes/main/courtyard_test.tscn` (`SceneRouter.TOWN_SCENE`) | — |
| 11 | Falaj routing | Feature | Planned (M11) | — | — |
| 12 | Residents, seal & blueprints | Feature | Planned (M12) (blueprint flags exist since M08) | — | — |
| 13 | Majlis & basic bonds | Feature | Planned (M13) (`GameState.data.bonds` reserved) | — | — |
| 14 | One full week | Meta (integration) | Planned (M14) | — | — |
| 15–23 | Magic & Echo, Signatures, Roster & XP, Surges, Crafting, Mentors, Bond tiers, Dialogue, Economy | Feature (Dialogue: Presentation) | Planned (M15–M24) | `EventBus.surge_hit` declared, unused | — |
| 24 | UI pass | Presentation | Planned (M25) | placeholder menus today | — |
| 25 | Audio | Presentation | Planned (M40) | — | — |

**Layer discrepancy recorded, not resolved:** `systems-index.md` places Input & pause ownership in Core;
ADR-0002 (Accepted) places it in Foundation. This document follows the ADR because `SceneRouter`, every field
scene and every modal depend on it (see Appendix A, D-04).

**Engine awareness (Foundation / Core):** physics-touching modules (`HumaidController`, `CameraRig`
sphere sweep, `Interactable` line of sight, `DungeonKit` colliders, fall guard in `DungeonField`,
`FieldEnemy` sight ray) sit on the unpinned 3D physics engine — HIGH (OQ-01). Every module that teleports
Humaid depends on the 4.5 interpolation re-architecture — HIGH (sourced, behaviour verified only by tests).

---

## 4. Module Ownership

### 4.1 Foundation

| Module | Owns | Exposes | Consumes | Engine APIs (risk) |
|---|---|---|---|---|
| **EventBus** (autoload) | Signal declarations only; no state | `day_advanced(day)`, `slot_changed(slot)`, `battle_finished(result)`, `surge_hit(district_id)` (Planned M19), `flag_set(flag, value)`, `before_save`, `state_loaded` | — | custom signals (LOW) |
| **GameState** (autoload) | `data: Dictionary` — the one serialisable state | `data`, `reset()`, `get_flag()`, `set_flag()` (sanitised; emits `flag_set`) | `StateSchema`, `EventBus` | — (LOW) |
| **StateSchema** (static) | Default shape, JSON-safety rules, validation | `defaults()`, `sanitize(value, from_json)`, `validate(state)` | registries (`Items`, `Chapters`, `Party`) | `is_finite`, `type_string` (LOW) |
| **SaveMigrations** (static) | Version detection, step migrations v0→v10 | `CURRENT = 10`, `UNKNOWN`, `detect_version()`, `migrate()` | `Items` (v10) | — (LOW) |
| **SaveService** (autoload) | Files in `user://saves/` (envelope, `.bak`, `.new.<usec>`, `.png`) | `save(slot, thumb)`, `load(slot)`, `peek(slot)`, `list_slots()`, `delete(slot)`, `last_error()`, `last_warning()`, `AUTOSAVE_SLOT = 0`; test seams `save_dir`, `fault` | `GameState`, `StateSchema`, `SaveMigrations`, `EventBus` | `FileAccess` (store_* → bool since 4.4), `DirAccess`, `JSON`, `Image.save_png`, `Time` (LOW) |
| **SceneRouter** (autoload) | The one scene transition in flight; pending battle setup + return point (token-paired); fade overlay | `go_to`, `fade_to`, `force_to`, `start_battle`, `take_pending_battle`, `finish_battle`, `take_return`, `resume_saved`, `is_transitioning`, `is_field_scene`, signals `transition_failed`, `transition_finished`; test seams `navigate`, `simulate_fades`, `clear_handoff` | `GameState` (player), `WorldState` (defeated) | `change_scene_to_file`, `ResourceLoader.exists`, `Tween`, `CanvasLayer` layer 120, `PROCESS_MODE_ALWAYS` (LOW) |
| **InputMode** (autoload) | Token stack of input modes (EXPLORE / BATTLE / MENU) | `current()`, `is_explore()`, `push(mode) -> token`, `release(token)`, `reset()`, `changed` | — | — (LOW) |
| **PauseLock** (static vars) | Owners of `SceneTree.paused` | `acquire(tree) -> token`, `release(tree, token)`, `held()`, `reset(tree)` | — | `SceneTree.paused` (LOW) |
| **InputHints** (autoload) | Last-used device | `device`, `hint(action)`, `device_changed` | — | `InputEvent` type checks (4.7 device IDs: avoided by type checks — LOW) |
| **Data definitions** (`scripts/data/`) | Resource classes: `AbilityDef`, `BattleBalance`, `BuildableDef`, `ChapterDef`, `CharacterDef`, `CombatantDef`, `EncounterDef`, `EnemyDef`, `ItemDef` | `@export` fields; `.tres` content in `data/` written by `tools/make_*.gd` | — | `Resource`, `load()` (LOW) |
| **Registries** (static) | Id → definition lookups: `Items` (cached), `Chapters`, `Party.ROSTER` | `def(id)`, `exists(id)` | `data/**` | `load()` (LOW) |
| **FrameStats** (pure) | Rolling frame-time window | `push`, `median_ms`, `p95_ms` | — | — |

### 4.2 Core

| Module | Owns | Exposes | Consumes | Engine APIs (risk) |
|---|---|---|---|---|
| **Calendar** (autoload) | Time changes (`_move_to`), missed-moon latch, game-over reason, weekly checkpoint | `day()`, `slot()`, `chapter()`, `current()`, `can_do()`, `spend()`, `advance_slot()`, `advance_day()`, `sleep()`, `return_from_dungeon()`, `skip_days()`, `mark_moon_done()`, `autosave()`, `rewind_point()`, `ensure_rewind_point()`, `rewind(go_there)`, `set/take_game_over_reason()`, `moon_missed`; seam `route_game_over` | `GameState.data.calendar`, `CalendarRules`, `Chapters`, `SaveService`, `SceneRouter`, `EventBus` | `await` signal (LOW) |
| **CalendarRules** (pure) | Slot order, dates, weeks, summer, moon phase, activity table | static rules | — | — |
| **HumaidController** | Humaid's body, interaction focus, hammer swing | `input_enabled`, `action_override`, `facing()`, test hooks | `Locomotion`, `InputMode`, `Interactable` | `CharacterBody3D.move_and_slide`, ray queries (physics engine unpinned — HIGH) |
| **Locomotion** (pure) | Walk/run/accel/turn rules | static functions | — | — |
| **CameraRig** | Third-person orbit, per-render-frame collision sweep | `recenter`, look input, zoom | `InputMode` | `PhysicsShapeQueryParameters3D` sphere sweep in `_process` (HIGH: physics engine) |
| **Interactable** (`Area3D`, layer 3) | Prompt + line-of-sight point | `interaction_point()`, prompt text | `InputHints` | `Area3D` (HIGH: physics engine) |

### 4.3 Feature

| Module | Owns | Exposes | Consumes | Engine APIs (risk) |
|---|---|---|---|---|
| **BattleEngine** + `BattleState`/`BattleUnit`/`TurnQueue`/`DamageCalc`/`BattleAI` (pure) | Turn order, damage, statuses, Grit, outcome; one seeded `RandomNumberGenerator` per battle | `current_actor()`, `act()`, `enemy_turn()` → event dictionaries | defs, `BattleBalance` | `RandomNumberGenerator` (LOW) |
| **EncounterRules**, **LevelGap** (pure) | Opening (advantage/rout/ambush/normal), level classification | static | — | — |
| **Party**, **PartyVitals**, **Progress** (static over GameState) | `party`, `vitals`, `delve`, `progress` keys | `members()`, `short_rest()`, `long_rest()`, `start_vitals()`, `store_after_battle()`, `add_xp()` | `GameState` | — |
| **FieldEnemy** (`CharacterBody3D`, layer 4) | Patrol/alert/chase/flee/give-up state machine | `engaged(opening)`, `claim_strike()`, `release_engagement()` | `EncounterRules`, `LevelGap` | ray queries, `move_and_slide` (HIGH: physics engine) |
| **DungeonLayout** (pure) | Grid cells, overlays, placement-id grammar, path lengths | `choose_spot`, `can_place`, `canonical_placement`, `apply_placements`, `path_length` | — | — |
| **DungeonKit**, **DungeonStructures** (builders) | Geometry from a layout | `build(layout, parent)`, `structure_for(id)` | `ToonMaterial` | `StaticBody3D`, `BoxShape3D`, `MeshInstance3D`, `OmniLight3D` (physics HIGH; light limits NOT SOURCEABLE) |
| **DungeonField** (base scene) | Field session: hand-off flag, travel owner, safe spot, fall guard, return-from-battle, Well exit | `begin_travel`/`end_travel`/`is_busy`, `can_open_bag`, signals `battle_requested`, `routed`, `town_requested`, `back_requested`; seam `auto_route` | `SceneRouter`, `Calendar`, `WorldState`, `PartyVitals`, `People`, `InputMode`, `PauseLock` | ray + capsule queries (HIGH), `reset_physics_interpolation` (4.5 re-arch — HIGH) |
| **BuildMode**, **BuildRules**, **Blueprints**, **Buildable** | Build modal, all-or-nothing payment, learned blueprints | `open`, `begin(kind)`, `confirm()`; `BuildRules.missing/pay` | `DungeonLayout`, `Inventory`, `WorldState`, `PauseLock`, `InputMode` | `Tween`, ghosts (LOW) |
| **PocketRoom** family (`SafeRoom`, `PitRoom`, `ShelterRoom`, `MaqhaRoom`, `StoreRoom`), **LadderClimb**, **SafeSpot** | Room contents, daily uses, climbs | `enter`/`leave`, `climb(h)` | `DungeonField` travel owner, `People`, `Storage`, `PartyVitals` | `OmniLight3D`, `Tween` (light limits NOT SOURCEABLE) |
| **WorldState**, **People** (static over GameState) | `world.defeated`, `world.built`, `world.salvage`; `person_<id>` flags | `mark_defeated`, `is_defeated`, `respawn_all`, `mark_built`, `is_built`, `built_in`, `salvage_available`, `take_salvage`; `People.state/set_state/sheltered/bring_home_sheltered` | `GameState` | — |
| **Inventory**, **Items**, **Storage** (static over GameState) | `inventory`, `storage` | `count/add/remove/give/entries`; `Items.def/exists/stack_max`; `Storage.store_all` | `GameState`, `data/items` | — |
| **SalvageNode** | One pile's visibility | `refresh()`, `take()` | `WorldState`, `Inventory`, `Calendar` | — |

### 4.4 Presentation

| Module | Owns | Consumes |
|---|---|---|
| **BattleController** (`scenes/battle/battle.tscn`) | Arena, command menu, targeting, event playback (driven from `_process`, no coroutines), battle camera, result screen. **Also commits the victory** (`PartyVitals.store_after_battle`, `Inventory.remove/give`, `Progress.add_xp`) — see TR-combat-007 gap | `BattleEngine`, `SceneRouter`, `InputMode`, `Calendar`, `EventBus` |
| **CalendarHud** | Date/slot/week/moon display | `Calendar.current()`; `slot_changed`, `day_advanced`, `state_loaded`, `flag_set` |
| **PauseMenu**, **SafeSpotMenu**, **InventoryScreen**, **PartyMenu** | Modal UIs; each holds a `PauseLock` token + `InputMode.MENU` token | `SaveService`, `Calendar`, `PartyVitals`, `Inventory`, `Party` |
| **boot**, **game_over** | Dev boot menu; game-over text + rewind button | `Calendar.take_game_over_reason()`, `Calendar.rewind()` |
| **FloatingText**, **DebugOverlay**, **ToonMaterial** use | Feedback, F3 overlay (`FrameStats`), shared toon/outline materials and group withering | `RenderingServer`/`Performance` monitors |

### 4.5 Dependency diagram

```
 Presentation   BattleController   CalendarHud   PauseMenu/SafeSpotMenu/Bag/PartyMenu   game_over
                     │   │              │             │          │                       │
 Feature        BattleEngine  PartyVitals/Party/Progress   DungeonField ─ BuildMode ─ PocketRooms
                     │            │                         │   │  │
                     │            │      FieldEnemy ────────┘   │  └── DungeonLayout/Kit/Structures
                     │            │      Inventory/Items/Storage/SalvageNode   WorldState/People
                     ▼            ▼                         ▼
 Core           Calendar ◄── CalendarRules/Chapters     HumaidController/Locomotion   CameraRig   Interactable
                  │  │  │
 Foundation       │  │  └──► SceneRouter ──► WorldState* ──► GameState ◄── SaveService ──► SaveMigrations
                  │  └─────► SaveService                       ▲    │            │
                  └────────► EventBus ◄────────────────────────┴────┘       StateSchema
                             InputMode   PauseLock   InputHints   Data defs + registries
 Platform       Godot 4.7.2 · Compatibility renderer · 3D physics (DEFAULT, unpinned)

 * SceneRouter → WorldState.mark_defeated is an upward call from Foundation into a Feature helper
   (ADR-0001 Decision 2). Recorded as a layering exception, OQ-07.
```

---

## 5. Autoloads (singletons) and why

Registered in `project.godot` `[autoload]`, in this order (Godot readies them in list order, before the main
scene `res://scenes/main/boot.tscn`):

| # | Autoload | Script | Why it is a singleton | Holds state? |
|---|---|---|---|---|
| 1 | `EventBus` | `scripts/autoload/event_bus.gd` | Cross-scene signals must outlive any scene; MASTER_PLAN §4 rule "systems talk through GameState and EventBus". First so every later autoload can connect in `_ready`. | No |
| 2 | `InputHints` | `input_hints.gd` | Sees every `_input` event regardless of scene; prompts everywhere read it. | Device only |
| 3 | `InputMode` | `input_mode.gd` | The mode must survive battle ↔ field scene swaps and be shared by every modal (ADR-0002). | Token stack |
| 4 | `GameState` | `game_state.gd` | The single serialisable state (ADR-0003, TR-save-007); scenes come and go, state stays. | Yes — all of it |
| 5 | `SaveService` | `save_service.gd` | File I/O over `GameState`; one place for the crash-safe write protocol. | Last error/warning, seams |
| 6 | `SceneRouter` | `scene_router.gd` | A scene change replaces the scene that asked for it, so the hand-off must live outside scenes (ADR-0001). Owns the fade overlay and runs while paused. | Pending battle/return, busy flag |
| 7 | `Calendar` | `calendar.gd` | Time must have exactly one writer (ADR-0004); needs `SaveService` and `SceneRouter`, so it is last. | Missed-moon latch, reason |

**Not autoloads but global through `class_name` static functions:** `PauseLock` (static vars), `WorldState`,
`Inventory`, `Items`, `Storage`, `Party`, `PartyVitals`, `Progress`, `People`, `Blueprints`, `Chapters`,
`StateSchema`, `SaveMigrations`, `CalendarRules`, `BuildRules`. Nine of the `scripts/logic/` classes
(`blueprints`, `inventory`, `party`, `party_vitals`, `people`, `progress`, `state_schema`, `storage`,
`world_state`) read or write `GameState.data` directly, so they are "pure" in the sense of node-free, not
in the sense of dependency-injected.

**Planned autoloads (MASTER_PLAN §5.2):** `TownService` **Planned (M10)**, `BondService` **Planned (M13)**,
`MagicService` **Planned (M15)**, `StoryService` **Planned (M23)**. Each must be added after `Calendar` if it
listens to time, and each new `GameState` key it owns needs a `SaveMigrations.CURRENT` bump (CLAUDE.md).

**Tension with the coding standard** ("all public methods must be unit-testable (dependency injection over
singletons)", `.claude/docs/coding-standards.md`): the project chose autoloads plus static helpers over
`GameState`, with **test seams instead of injection** — `SaveService.save_dir` and `fault`,
`SceneRouter.navigate` / `simulate_fades` / `clear_handoff()`, `Calendar.route_game_over` /
`clear_failure()`, `DungeonField.auto_route`, `PauseLock.reset()`, `InputMode.reset()`,
`BattleController.rng_seed` / `randomize_seed`, and tests resetting `GameState.reset()` in `before_each`.
This is documented, not resolved — OQ-03.

---

## 6. Scene Flow

All scene changes go through `SceneRouter` (control-manifest Foundation rule; ADR-0001). One transition at a
time; `force_to` is the only override (terminal game over).

```
                         ┌───────────────────────── boot.tscn (dev menu, main scene) ───────────────────────┐
                         │ go_to / fade_to                                                                  │
        ┌────────────────┼──────────────┬──────────────────┬──────────────────┬──────────────┐             │
        ▼                ▼              ▼                  ▼                  ▼              ▼             │
 courtyard_test     test_room     layer_1/section_a   calendar_test     shader_lab    perf_baseline        │
 (TOWN_SCENE        (DungeonField) (DungeonField)     (sandbox)         (look)        (perf)               │
  stand-in until        │               │                                                                  │
  Town, M10)            │ start_battle(encounter, opening, enemy_id, return scene/pos/yaw) → token        │
        │  Well (morning│/afternoon)    ▼                                                                  │
        └──────────────►│         battle.tscn ── take_pending_battle() on ready                            │
                        │               │ finish_battle(result, token)                                     │
                        │   victory ◄───┤ (WorldState.mark_defeated; fade back; take_return(scene) restores │
                        │               │  Humaid's pos + yaw, brief invulnerability)                      │
                        │               └── defeat ──► game_over.tscn (reason &"defeat")                   │
  Calendar._move_to: missed moon ── force_to ──────► game_over.tscn (reason &"moon")                       │
                                                         │ Calendar.rewind(): load slot 0 → resume_saved() │
                                                         │   → saved field scene, or TOWN_SCENE fallback   │
                                                         └── "Back to menu" ───────────────────────────────┘
  Safe spot "Go back to town" (long rest, Calendar.return_from_dungeon) ── fade_to(TOWN_SCENE)
  Pause menu "Load (slot 1)": SaveService.load → state_loaded → field scene listener → resume_saved()
```

- **Field scenes a save may point at** (`SceneRouter.FIELD_SCENES`): `courtyard_test.tscn`, `test_room.tscn`,
  `layer_1/section_a.tscn`. Anything else falls back to `TOWN_SCENE`.
- **Pocket rooms are not scenes**: they are nodes in the section scene far off-map (`400 + 40·slot`),
  entered by a fade under the `DungeonField` travel owner (TR-dungeon-009 partial).
- **Planned:** real town district scene replaces the courtyard as `TOWN_SCENE` **(M10)**; further Layer 1
  sections and later layers **(M28–M33)**; the game-over Maitha scene **(story milestones)**; a real title
  and save UI **(M25)**; dialogue/cutscene overlays **(M23)**. The dev `boot.tscn` remains the main scene until
  a title screen exists (**Planned (M25)**).

---

## 7. Data Flow

All flows run on the main thread. The project starts no threads (`Thread`, `WorkerThreadPool`,
`load_threaded_*` are unused), so no flow crosses a thread boundary.

### 7.1 Frame update path (field)

```
InputEvent ─► InputHints._input (device)                                  [sync]
          ─► InputMode.current() gate (EXPLORE only)                       [shared state read]
          ─► HumaidController._physics_process: Locomotion.input_to_direction(stick, camera yaw)
                → velocity → move_and_slide()                              [sync, physics tick]
          ─► CameraRig._process: orbit + sphere sweep every render frame   [sync, render tick]
          ─► FieldEnemy._physics_process: sight cone + world ray → state machine → engaged(opening)
          ─► DungeonField._on_engaged → SceneRouter.start_battle(...)      [signal → sync call]
Rendering: ToonMaterial shared materials; physics interpolation smooths 60 Hz physics at render rate.
```

### 7.2 Event / signal path

| Signal | Producer | Consumers | Kind |
|---|---|---|---|
| `EventBus.day_advanced(day)` | `Calendar._move_to` | `CalendarHud`, `SalvageNode` | signal |
| `EventBus.slot_changed(slot)` | `Calendar._move_to` (after `day_advanced`) | `CalendarHud` | signal |
| `EventBus.flag_set(flag, value)` | `GameState.set_flag` | `CalendarHud` (moon task) | signal |
| `EventBus.before_save` | `SaveService.save` (first step) | `DungeonField`, `courtyard_test` (write `player` scene/pos/yaw) | signal, synchronous before sanitise |
| `EventBus.state_loaded` | `SaveService.load` (after validated swap) | `Calendar` (clear latch), `CalendarHud`, `SalvageNode` (refresh), `DungeonField` / `courtyard_test` (navigate or re-apply) | signal |
| `EventBus.battle_finished(result)` | `BattleController` | none today | signal |
| `EventBus.surge_hit(district_id)` | — | — | **Planned (M19)** |
| `SceneRouter.transition_finished / transition_failed` | `SceneRouter` | `Calendar.ensure_rewind_point` (await), `DungeonField` (give control back) | signal |
| `Calendar.moon_missed(chapter)` | `Calendar._miss_moon` | tests, calendar sandbox | signal |
| `InputMode.changed`, `InputHints.device_changed` | autoloads | prompts, player, camera | signal |

Data itself is shared through `GameState.data` (shared state); rules are synchronous static calls.

### 7.3 Save / load path

```
SAVE (SafeSpotMenu → SaveService.save(1, thumb)):
  EventBus.before_save ─► scenes write GameState.data.player
  StateSchema.sanitize + validate ─► envelope {schema_version: CURRENT, game_version, saved_at, state}
  write slot_1.json.new.<usec> ─► re-read + decode ─► rotate valid primary → .bak ─► promote ─► clean ─► thumbnail
LOAD (PauseMenu → SaveService.load(1); Calendar.rewind → load(0)):
  candidates primary → newest staging → .bak; each: parse → detect_version → migrate → sanitise → validate
  first good one ─► GameState.data = state ─► EventBus.state_loaded ─► listeners (7.2)
PEEK (Calendar.rewind_point): same decode, no swap.
```

Serialisation is owned by `SaveService` (I/O), `StateSchema` (shape) and `SaveMigrations` (versions). Each
Feature module owns the *meaning* of its `GameState` key (section 8).

### 7.4 Initialisation order

1. Engine loads `project.godot`; global `class_name` scripts are registered.
2. Autoloads ready in order: `EventBus` → `InputHints` → `InputMode` → `GameState` (`reset()` →
   `StateSchema.defaults()`) → `SaveService` → `SceneRouter` (builds fade layer, `PROCESS_MODE_ALWAYS`) →
   `Calendar` (connects `state_loaded`).
3. Main scene `boot.tscn`.
4. A field scene's `_ready`: build world → connect `before_save`/`state_loaded`/`transition_failed` → add
   `CalendarHud`, bag, pause menu → drop defeated enemies (`WorldState`) → `take_return(scene_file_path)` →
   place Humaid + `reset_physics_interpolation()` → `Calendar.ensure_rewind_point()` (awaits the fade).
5. The battle scene's `_ready`: `InputMode.push(BATTLE)` → `SceneRouter.take_pending_battle()` → seed →
   `BattleEngine.new(...)`.

### 7.5 Battle hand-off (sequence)

```
DungeonField          SceneRouter               battle.tscn / BattleController        GameState
  │ start_battle ───────►│ token, pending{battle, return}                                 │
  │ (_begin_handoff)     │ fade_to(BATTLE_SCENE) ─────►│ _ready: take_pending_battle()     │
  │                      │                             │ ... turns (BattleEngine) ...      │
  │                      │                             │ victory: store vitals, items, XP ─►│
  │                      │◄── finish_battle(result,tok)│                                   │
  │                      │ victory: WorldState.mark_defeated ──────────────────────────────►│
  │◄── fade_to(return)   │ defeat: fade_to(GAME_OVER) (+ Calendar reason &"defeat")         │
  │ _ready: take_return(scene) → pose, invulnerable                                         │
```

---

## 8. Persistence

### 8.1 What is saved (`GameState.data`, schema v10)

| Key | Owner (meaning) | Shape | Since |
|---|---|---|---|
| `calendar` | `Calendar` (only writer, via `_move_to`) | `{day, slot, chapter}` | v0 / chapter v6 |
| `flags` | shared bag; writers listed below | `{name → JSON value}` | v0 |
| `party` | `Party` | `[leader, a, b]` or `[]` = default | v0 |
| `inventory` | `Inventory` | `{item id → 1..stack_max}` | v0 / caps v10 |
| `town`, `bonds` | reserved | `{}` | v0; **Planned (M10, M13)** |
| `player` | field scenes on `before_save` | `{scene, position[3], yaw}` | v1 |
| `world` | `WorldState` | `{defeated, built, salvage}` | v2 / v7 / v10 |
| `vitals` | `PartyVitals` | `{id → {hp, grit}}`, missing = full | v3 / v5 |
| `progress` | `Progress` | `{level, xp}` | v4 |
| `delve` | `PartyVitals` | `{short_rests_left}` | v5 |
| `storage` | `Storage` | `{item id → count}` | v8 |

**Flag namespaces in use (convention only, not an ADR — TR-dungeon-012 partial):** `moon_done_<chapter>`
(Calendar), `blueprint_<kind>` (Blueprints), `person_<id>` (People), `<room>:<section>` daily room uses and
one-time chests (pocket rooms / section scripts), scene-specific flags (e.g. the courtyard crate).

**Not saved (by design):** missed-moon latch and game-over reason (Calendar), `InputMode` stack, `PauseLock`
owners, router hand-off, battle state mid-fight (a battle cannot be saved).

### 8.2 Files and slots

- `user://saves/slot_N.json` (+ `.bak`, transient `.new.<usec>`, `slot_N.png` 320×180 thumbnail).
- **Slot 0** = weekly checkpoint / rewind point (`SaveService.AUTOSAVE_SLOT`, written by `Calendar.autosave`).
- **Slot 1** = the player's save, only at safe spots (`SafeSpotMenu`); the pause menu can only load it.
- A full save/load UI with more slots: **Planned (M25)**.

### 8.3 Rules

Saves are untrusted input; versions live only on the envelope; any new `GameState` key ⇒ bump
`SaveMigrations.CURRENT`, add a migration, validation, defaults and a migration test (CLAUDE.md, ADR-0003);
a migration never silently drops player items (excess goes to storage); definitions are referenced by id,
never by resource path (MASTER_PLAN §5.3).

---

## 9. API Boundaries

GDScript contracts as built (abridged; full lists in the ADR Key Interfaces sections).

```gdscript
# SceneRouter (ADR-0001) — Foundation
func fade_to(scene_path: String) -> bool          # false if a transition is in flight
func force_to(scene_path: String) -> bool         # terminal only (game over); cancels hand-offs
func start_battle(encounter: EncounterDef, opening: StringName, enemy_id: StringName,
        return_scene: String, position: Vector3, yaw: float) -> int   # token > 0, or 0 = refused
func take_pending_battle() -> Dictionary          # consumed once by battle.tscn
func finish_battle(result: Dictionary, token: int) -> bool            # stale token ignored
func take_return(scene_path: String) -> Dictionary                    # consumed once by the field scene
func resume_saved() -> StringName                 # &"resumed" | &"fallback" | &"busy"
func is_transitioning() -> bool
```
Invariants: callers never call `change_scene_to_file` themselves; a refused request changes nothing; a failed
change emits `transition_failed` and clears the hand-off.

```gdscript
# InputMode / PauseLock (ADR-0002) — Foundation
func push(mode: StringName) -> int ; func release(token: int) -> void
static func acquire(tree: SceneTree) -> int ; static func release(tree: SceneTree, token: int) -> void
# DungeonField travel owner
func begin_travel(owner: Object) -> bool ; func end_travel(owner: Object) -> void ; func is_busy() -> bool
```
Invariants: every owner releases exactly its own token (double release harmless); only `PauseLock` writes
`SceneTree.paused`; a hand-off supersedes travel.

```gdscript
# SaveService / GameState (ADR-0003) — Foundation
func save(slot: int, thumbnail: Image = null) -> Error
func load(slot: int) -> Error                     # swaps GameState.data only after full validation
func peek(slot: int) -> Dictionary                # same decode as load, no swap; {} if none usable
func set_flag(flag: StringName, value: Variant) -> bool   # refuses non-JSON values
```
Guarantees: nothing half-loads; `state_loaded` fires only after a validated swap; a failed save before
promotion leaves the previous generation intact.

```gdscript
# Calendar (ADR-0004) — Core
func advance_slot() -> bool ; func advance_day() -> bool ; func sleep() -> bool
func return_from_dungeon() -> void ; func skip_days(n: int, reason_text := "") -> void
func can_do(activity: StringName) -> String ; func spend(activity: StringName) -> String
func ensure_rewind_point() -> void                # awaits transition_finished first
func rewind(go_there: bool = true) -> Error
```
Invariants: nothing else writes `GameState.data.calendar`; on a day change the deadline is decided before
any gameplay signal; nothing is emitted on the day of a miss.

```gdscript
# DungeonLayout (ADR-0005) — Feature, pure
func can_place(id: String) -> bool ; func canonical_placement(id: String) -> String
func apply_placements(ids: Array) -> Array[String] # accepted ids only
func path_length(from: Vector2i, to: Vector2i, built: Dictionary = {}) -> int
# BattleEngine — Feature, pure (no ADR yet: TR-combat-002/003)
func _init(party: Array[CharacterDef], encounter: EncounterDef, opening: StringName = &"normal", ...)
        # + seed, balance, battle items, start_vitals (see battle_engine.gd)
func act(unit: BattleUnit, ability: AbilityDef, targets: Array[BattleUnit]) -> Array[Dictionary]
func enemy_turn() -> Array[Dictionary]
```

**Engine types in interfaces:** `SceneTree`, `Image`, `Error`, `Resource` subclasses, `Vector2i/Vector3`,
`StringName`, `Dictionary` — all pre-4.4 and unchanged in 4.5–4.7 per the reference (no row in
`breaking-changes.md`). Untyped `Dictionary` returns in these ADR interfaces stand; the deprecated-patterns
rule against untyped collections applies to new code (control-manifest, Unresolved).

---

## 10. Testing Strategy

- **Framework**: GUT 9.7.1 (`addons/gut/`, config `.gutconfig.json`). The studio's generic gdUnit4 CI command
  in `.claude/docs/coding-standards.md` is **not** used; `bash tools/check.sh` is the gate (CLAUDE.md wins).
- **Layout**: `tests/` mirrors `scripts/` by domain — `tests/autoload/`, `tests/logic/` (+ `logic/battle/`),
  `tests/battle/`, `tests/dungeon/`, `tests/components/`, `tests/main/`, `tests/player/`, plus
  `test_sanity.gd` and `test_perf_baseline.gd` (`project.yaml` `engine.test_root: tests`; the studio's
  `tests/unit|integration/` split is not used — OQ-10).
- **Pyramid**:
  1. Pure logic (`scripts/logic/**`, `DungeonLayout`, `BattleEngine`, `CalendarRules`, `SaveMigrations`,
     `StateSchema`) — unit tests, deterministic (fixed seeds, no wall-clock).
  2. Autoload behaviour through seams (`SceneRouter.navigate = false` + `simulate_fades`, `SaveService.save_dir`
     temp folder + `fault` injection, `Calendar.route_game_over = false`).
  3. Scene integration in GUT: instantiate field/battle scenes with `auto_route = false`, drive test hooks
     (`HumaidController` move override, `BattleController` playback speed and seed).
  4. Smoke: every main scene booted headless with zero `ERROR`/`SCRIPT ERROR` lines (`tools/smoke.gd`), and a
     navigation flow (`tools/smoke_flow.gd`) — real scene changes, which GUT cannot do without replacing its
     own scene.
  5. Render: Xvfb + `opengl3` screenshots of every main scene and render assertions (`tools/image_compare.gd`).
- **Gate** (`tools/check.sh`, 5 steps): import → GUT (fails on 0 tests or any non-passing) → smoke (9 scenes)
  → flow → screenshots + image checks. Never piped through grep/tail in the same command that commits.
- **Evidence**: visual/UI changes need a retained screenshot in `production/qa/evidence/`
  (coding-standards); per-milestone external review and Kayed's playtest close each milestone.
- **Not automatable here**: Windows file locks during save rename (TR-save-012, manual on Kayed's PC); GTX 980
  frame times (perf on target hardware).

---

## 11. Performance Budgets

| Budget | Value | Source | How it is checked today |
|---|---|---|---|
| Frame rate | 60 fps, 16.6 ms | `project.yaml` `performance.*` | `DebugOverlay` (F3) median/p95 via `FrameStats`; `perf_baseline.tscn` |
| Draw calls | ≤ 500 (colour pass; shadow passes add up to ~2×) | `project.yaml`, MASTER_PLAN §5.1 | `perf_baseline.tscn` (~400 meshes) + overlay counters |
| Visible triangles | ≤ 150k | MASTER_PLAN §5.1 | `perf_baseline.tscn` |
| Shadows | 1 shadowed directional light, 2 PSSM cascades, 60 m | MASTER_PLAN §5.1 (M01) | scene setup |
| Textures | 256–512 px palette textures | MASTER_PLAN §5.1 | `/asset-audit` (Planned) |
| Outlines | inverted hull on characters/props only, shadowless, never `next_pass` | MASTER_PLAN §5.1 (M02) | `ToonMaterial`, render check `outline_shadow_*` |
| Local lights | soft fills that fade to zero; count limit per object **NOT SOURCEABLE** for the Compatibility renderer | MASTER_PLAN §5.1 | render check `lantern_*` |
| Memory | ≤ 4096 MB | `project.yaml` | not measured yet |
| Target | GTX 980, 1080p, Compatibility (OpenGL 3.3) | CLAUDE.md, `project.yaml` | Kayed's playtest; **Planned (M42)** performance pass |

Open measurement: a section with every pocket room built (lights + geometry off-map) on the GTX 980
(TR-dungeon-013 gap, M08 review #10). Pocket rooms sit in the same scene, so they cost draw calls unless
culled or hidden; their culling policy is undecided (OQ-06).

---

## 12. ADR Audit

| ADR | Engine Compat | Version | GDD Linkage | Conflicts with this document | Valid on 4.7.2 |
|---|---|---|---|---|---|
| ADR-0001 Scene router | ✅ | ✅ 4.7.2 | ✅ (stale "no studio GDD yet" row; save.md not listed) | Declares no dependency but consumes ADR-0003 data; upward call into `WorldState` (OQ-07) | ✅ |
| ADR-0002 Input & pause | ✅ | ✅ | ✅ | Layer: ADR says Foundation, systems-index says Core (this document follows the ADR) | ✅ |
| ADR-0003 Save schema | ✅ | ✅ | ✅ | Missing `before_save`, slot ownership, `save_dir` seam, flag namespaces, save-during-transition guard | ✅ |
| ADR-0004 Calendar | ✅ | ✅ | ✅ | Post-load navigation owned twice (OQ-04); long rest + time cost not one entry point | ✅ |
| ADR-0005 Dungeon layout | ✅ | ✅ | ✅ | Verification (1) open: physics engine unpinned (OQ-01); relies on ADR-0002 undeclared | ⚠️ pending OQ-01 |

**Traceability:** 38 covered, 13 partial, 8 gaps (section 2). No requirement in the Foundation or Core layer
is a gap; all 8 gaps are Feature-layer or cross-cutting.

---

## 13. Required ADRs

**Must have before the next Foundation/Core work (M10 adds a town scene, a service autoload and save keys):**

1. `pin-3d-physics-engine` — set `physics/3d/physics_engine` explicitly to the engine the gate passes under,
   correct `project.yaml`, close ADR-0005 Verification (1) → TR-dungeon-011, TR-dungeon-010, TR-combat-011/012.
2. `data-resources-and-registries` — `.tres` definitions, ids, registries, validation; whether
   `CalendarRules` tables move to data → TR-combat-001, TR-inventory-001, TR-calendar-008.
3. `autoloads-and-testability` — which services are autoloads (incl. Planned Town/Bond/Magic/Story services),
   load order, and the "test seams over injection" policy vs the coding standard (OQ-03).
4. `post-load-navigation-owner` — exactly one party navigates after a load (OQ-04); may be an ADR-0004 or
   ADR-0001 amendment rather than a new ADR.
5. `event-bus-contract` — the EventBus signal list, ordering guarantees, who may emit each; `surge_hit` and
   `battle_finished` consumers (OQ-08).

**Should have before the relevant system is built:**

6. `battle-attempt-commit-and-rollback` — TR-combat-007, TR-inventory-007, TR-inventory-003 (before M15/M18
   touch battle results).
7. `battle-engine-pure-logic-and-seeded-rng` — TR-combat-002, TR-combat-003 (before M15 Magic & Echo).
8. `field-enemy-perception-and-strike` — TR-combat-011, TR-combat-012 (after #1).
9. `dungeon-render-budget-and-pocket-rooms` — TR-dungeon-013, TR-dungeon-009 (needs the GTX 980 measurement;
   before M28 full Layer 1).
10. `town-district-and-plots` **Planned (M10)**, `falaj-water-simulation` **Planned (M11)** — written with their
    GDDs.

**Can defer to implementation:**

11. `flag-namespaces` (amend ADR-0003) — TR-dungeon-012.
12. `teleport-interpolation-reset-rule` (amend ADR-0002 or ADR-0005).
13. `dialogue-addon-choice` **Planned (M23)** — Dialogue Manager on 4.7 is NOT SOURCEABLE from the reference;
    fallback JSON format per MASTER_PLAN §5.3.

**ADR amendments listed by the 2026-12-02 review and still open** (no ADR is edited by this run): ADR-0001
`Depends On: ADR-0003`; ADR-0003 `before_save`, `save_dir`, slots 0/1, transition guard on `save()`,
thumbnails, Windows file-lock result; ADR-0004 post-load navigation and long rest; ADR-0005 physics pin,
fall guard, interpolation reset, ADR-0002 dependency.

---

## 14. Architecture Principles

1. **One owner per piece of shared state, enforced by tokens.** Scene changes (SceneRouter), time
   (Calendar `_move_to`), input mode (InputMode tokens), pause (PauseLock tokens), Humaid's movement
   (travel owner), persistent state (GameState). Every one of these was a reproduced bug before it had an owner.
2. **Rules are node-free; scenes present.** Game rules live in `RefCounted` classes under `scripts/logic/` and
   are tested headless; scenes feed input in and animate results out.
3. **Saves and saved ids are untrusted input.** Parse → recognise → migrate → sanitise → validate before any
   swap; refuse unknown shapes; never lose player items.
4. **Data, not code, for content and balance.** Definitions are Resources with stable string ids in `data/`;
   balance in `data/balance/*.tres`; script defaults are neutral so code changes cannot rebalance silently.
5. **The gate is the truth.** `tools/check.sh` must be green — import, tests, smoke, flow, screenshots — and
   the Compatibility renderer is kept so the cloud renders what the GTX 980 shows.

---

## 15. Open Questions

| ID | Question | Priority | Must be resolved before | Resolution path |
|---|---|---|---|---|
| OQ-01 | **3D physics engine is unpinned.** `project.godot` has no `physics/3d/physics_engine` (= `DEFAULT`); `project.yaml` claims `Godot Physics 3D`; the reference says Jolt is default for *new* projects since 4.6 and existing projects keep their setting. What `DEFAULT` resolves to on this 4.7.2 project is NOT SOURCEABLE. Static colliders, ramps, fall-guard and sight/strike rays depend on it. | High | M10 (new town collision) | ADR `pin-3d-physics-engine`; check `PhysicsServer3D` at runtime, set the key, re-run the gate |
| OQ-02 | **Five ADRs the 2026-12-02 review says are missing**: data-resources-and-registries; battle-attempt-commit-and-rollback; battle-engine-pure-logic-and-seeded-rng; field-enemy-perception-and-strike; dungeon-render-budget-and-pocket-rooms (8 gap TRs). | High | Per section 13 | `/architecture-decision` each |
| OQ-03 | **Coding standard "dependency injection over singletons" vs seven autoloads** and nine static logic classes that read `GameState` directly. Tests use seams and `GameState.reset()` instead of injection. Keep (and document the seam policy) or inject state into logic classes? | Medium | Before the Planned M10–M23 service autoloads | ADR `autoloads-and-testability` |
| OQ-04 | **Post-load navigation has two owners.** `state_loaded` listeners (`DungeonField._on_state_loaded`, `courtyard_test`) call `SceneRouter.resume_saved()`, and `Calendar.rewind()` also calls it after `SaveService.load()`. Harmless today (rewind runs from `game_over`, which does not listen; the calendar sandbox uses `go_there = false`). If rewind is ever offered from a field scene, the listener navigates first and `rewind()` then returns `ERR_BUSY` although the load and navigation succeeded. | Medium | Any rewind/load offered from a field scene (e.g. M25 save UI, M14 week loop) | Amend ADR-0004 or ADR-0001: one party navigates — the caller of `load`, or the listener |
| OQ-05 | Long rest is three calls in sequence by callers (`PartyVitals.long_rest()`, which itself calls `WorldState.respawn_all()`, then `Calendar.return_from_dungeon()` or `Calendar.sleep()`), in `SafeSpotMenu` and `DungeonField`. One entry point? | Low | M14 (one full week) | Amend ADR-0004 or a rest ADR (TR-combat-010) |
| OQ-06 | Pocket rooms live in the section scene far off-map with `OmniLight3D`s; render cost, culling and the Compatibility renderer's light limits (NOT SOURCEABLE) are unmeasured. | Medium | M28 (full Layer 1) | GTX 980 measurement; ADR `dungeon-render-budget-and-pocket-rooms` |
| OQ-07 | `SceneRouter` (Foundation) calls `WorldState.mark_defeated` (Feature helper) on victory — an upward dependency. Accept as an exception, or emit and let the field own it? | Low | Next change to the battle hand-off | ADR-0001 amendment |
| OQ-08 | `EventBus.battle_finished` has no consumer; `surge_hit` is declared for M19. Is EventBus a closed, ADR-governed list? Who may emit what? | Low | M15/M19 | ADR `event-bus-contract` |
| OQ-09 | Input map: keys stored with `device: 16`, mouse `32`, and the `move_*`, `run`, `interact`, `cam_*`, `build`, `inventory`, `pause` joypad events with `device: 0` (only the first pad), while `ui_*` joypad events use `-1` (all pads). The 4.7 `DEVICE_ID_*` values are NOT SOURCEABLE from the reference. Intentional? | Low | M43 (release) or first second-controller report | Check how the input map was generated (`tools/setup_input.gd`) and the 4.7 docs; record in ADR-0002 |
| OQ-10 | Test layout `tests/<domain>/` vs the studio's `tests/unit/` + `tests/integration/` (and Logic-story evidence path `tests/unit/[system]/`). | Low | Next `/story-done` that checks evidence paths | Record the project override (`engine.test_root: tests`) in `project.yaml` notes or a testing ADR |
| OQ-11 | `BattleController` (Presentation) both animates and commits victory to `GameState` (vitals, items, XP). | Medium | M15 (Magic & Echo changes battle results) | Part of `battle-attempt-commit-and-rollback` |
| OQ-12 | `save()` itself does not refuse during a scene transition (load and `autosave` do); callers are guarded today. | Low | M25 save UI | ADR-0003 amendment (TR-save-009) |

---

## Appendix A — Decisions taken without asking (guided, non-interactive run)

| # | Where the skill would ask | Option taken | Why |
|---|---|---|---|
| D-01 | Phase 0a — no engine reference module for Core/Data | Read the four project-wide docs + physics, input, ui, rendering, navigation, audio, animation modules; skipped networking | Domains present in code/systems-index; ambiguous ones read per the skill rule |
| D-02 | Phase 0b — `design/gdd/game-concept.md` absent (skill would stop at `standard`) | Proceeded with `docs/design/GDD.md` + `docs/MASTER_PLAN.md` §1–§4 as the concept record | Brownfield adoption; `systems-index.md` names those as its source concept; the task said document as built |
| D-03 | Phase 0d — HIGH-risk domains (`[A]/[B]/[C]`) | `[A]` Proceed, flag HIGH-risk domains throughout | Recommended option |
| D-04 | Phase 1 — layer approval | Followed the Accepted ADRs where they disagree with `systems-index.md` (Input & pause in Foundation) | ADRs are binding; discrepancy recorded in section 3 |
| D-05 | Phase 0e — existing `architecture.md` | None existed; full walkthrough, version 1 | Nothing to update |
| D-06 | Workflow `standard` scope ("system layer map + critical ADR list only") | Wrote the fuller document (ownership, data flow, autoloads, scene flow, persistence, API boundaries, testing, budgets, open questions) | The request asked for those sections; `docs.density: balanced` sets depth |
| D-07 | Phases 1–4 — approval of each section | Approved as reverse-documented from code; planned parts marked `Planned (Mxx)` | Brownfield: the code is the decision record |
| D-08 | Phase 0b — TR numbering | Reused the 59 registered TR-IDs; added no provisional IDs | Every scanned requirement matched an `active` registry entry |
| D-09 | Phases 5–6 — new ADRs | Listed only; no ADR written or edited | Task scope: no ADR/GDD/code edits |
| D-10 | Phase 7 — write approval (`[A]/[B]/[C]`) | `[A]` write now | Recommended option |
| D-11 | Phase 7b — TD-ARCHITECTURE / LP-FEASIBILITY | Skipped — lean mode | Skill rule for `review_mode: lean` |
| D-12 | Phase 7b Step 4 — Document Status update | Recorded both gates as skipped in Document Status | Recommended option |
| D-13 | Known open items (physics engine, five missing ADRs, DI vs autoloads, post-load navigation) | Included as OQ-01…OQ-04, not resolved | Task instruction |
| D-14 | Engine claims without a reference entry | Marked `NOT SOURCEABLE` (physics `DEFAULT` resolution, Compatibility light limits, Shader Baker on Compatibility, 4.7 device-ID values, Dialogue Manager on 4.7) | Task instruction |
| D-15 | Phase 8 — session state | Appended a short extract to `production/session-state/active.md` | Skill Phase 8 Step 1; `active.md` appends are exempt from the ask rule |

## Appendix B — Sources

- Code: `scripts/autoload/*.gd`, `scripts/logic/**/*.gd`, `scripts/data/*.gd`, `scripts/{battle,dungeon,ui,main,player,components}/*.gd`
- Config: `project.godot` (autoloads, input map, layers, `physics/common/physics_interpolation`, renderer), `project.yaml`
- Gate: `tools/check.sh`, `tools/smoke.gd`, `tools/smoke_flow.gd`, `tools/screenshot.gd`, `tools/image_compare.gd`
- Architecture: ADR-0001…0005, `control-manifest.md`, `architecture-review-2026-12-02.md`, `requirements-traceability.md`, `tr-registry.yaml`
- Design: `design/gdd/*.md`, `docs/MASTER_PLAN.md` §1–§5, §10–§11
- Engine: `docs/engine-reference/godot/{VERSION,breaking-changes,deprecated-apis,current-best-practices}.md`, `modules/{physics,input,ui,rendering,navigation,audio,animation}.md`
