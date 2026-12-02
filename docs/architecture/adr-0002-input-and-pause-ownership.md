# ADR-0002: Input and pause are owned by tokens; Humaid's movement has one travel owner

## Status

Accepted

> Already built (InputMode M05, PauseLock M06, travel ownership M08, the bag's predicate M09).
> Recorded after the fact on 2026-12-02 when the project adopted the studio framework.

## Date

2026-12-02

## Last Verified

2026-12-02 (against `scripts/autoload/input_mode.gd`, `scripts/logic/pause_lock.gd`,
`scripts/dungeon/dungeon_field.gd`, `scripts/ui/inventory_screen.gd` at M09)

## Decision Makers

Kayed (creative director); Claude (lead developer); Codex review findings M03 #7, M05 #7,
M06 #1/#3, M08 #3 and M09 #6 forced the shape.

## Summary

Several modals (battle, pause menu, safe-spot menu, bag, party menu, build mode) and several movers
(ladders, room doors, battle and town hand-offs) competed for the input mode, `SceneTree.paused` and
control of Humaid, and out-of-order teardown stranded the game (exploration disabled, tree left
paused). Decided: every owner holds a token — `InputMode.push()/release(token)` for the input mode,
`PauseLock.acquire()/release(token)` for pause — and `DungeonField` grants Humaid to one travel owner
at a time (`begin_travel`/`end_travel`/`is_busy`), with hand-offs superseding travel; the bag opens
only if its owning scene's `can_open` predicate agrees.

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7.2 (Compatibility renderer, OpenGL 3.3) |
| **Domain** | Input / Core |
| **Layer** | Foundation |
| **Knowledge Risk** | LOW — only long-standing Godot 4.x APIs are used |
| **References Consulted** | `docs/engine-reference/godot/VERSION.md` (no input-module entry covers these APIs) |
| **Post-Cutoff APIs Used** | None |
| **Verification Required** | Out-of-order teardown with a menu open restores exploration; tree unpauses only after every owner releases |

Engine APIs actually used: `SceneTree.paused`, `Node.PROCESS_MODE_ALWAYS` (menus/bag run while
paused), `InputEvent.is_action_pressed()`, `Viewport.set_input_as_handled()`, `_unhandled_input`,
`Input.mouse_mode` (`MOUSE_MODE_CAPTURED` / `MOUSE_MODE_VISIBLE`), `Callable.is_valid()` / `call()`,
`Node.set_physics_process()` (freezing field enemies), static variables on a `RefCounted` class
(`PauseLock`), custom signals.

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | ADR-0001 (`SceneRouter.is_transitioning()` counts as busy) |
| **Enables** | Future modals (dialogue, cutscenes) and movers (new traversal) plug into the same tokens |
| **Blocks** | None (already built) |
| **Ordering Note** | Any new modal must take both an InputMode token and a PauseLock token if it pauses |

## Context

### Problem Statement
Exploration, battle and menus use different actions (RB is `run` in exploration; battle uses
`ui_*`). Modals open and close in any order, scenes can be freed mid-animation, and a scene fade
can start while a menu or a ladder climb owns Humaid.

### Current State (before the decision; the bugs that forced it)
- **M03 review #7:** input actions were not scoped by mode; battle actions could also trigger exploration actions.
- **M05 review #7 (high, reproduced):** a plain mode stack popped by "the top" — a battle freed
  under an open pause menu popped the wrong entry and stranded a mode, disabling exploration.
- **M06 review #3 (medium):** the safe-spot and pause menus each set `paused` themselves; closing
  one unpaused the other; "Go back to town" closed the menu before the router owned the hand-off,
  so the dungeon ran for a moment.
- **M06 review #1:** input was live during the battle fade.
- **M08 review #3 (medium):** pocket-room door fades and ladder climbs had no shared ownership of Humaid.
- **M09 review #6 (medium, reproduced):** the bag could take pause/input ownership during a hand-off.

### Constraints
- Several modals can be stacked (e.g. pause over a battle in tests; party menu in a safe room).
- Releases can happen in any order, or twice (teardown in `_exit_tree`).
- Tests must be able to reset global state.

### Requirements
- Battle input only while BATTLE is the active mode; Humaid ignores movement outside EXPLORE.
- The tree stays paused until every pausing modal has closed.
- One mover owns Humaid at a time; a hand-off always wins.

## Decision

1. **InputMode owner tokens** (`scripts/autoload/input_mode.gd`): modes `EXPLORE`, `BATTLE`, `MENU`.
   `push(mode) -> int` appends `{token, mode}`; `release(token)` removes exactly that entry wherever
   it sits (no-op if gone); `current()` is the top entry or `EXPLORE` when empty; `changed(mode)` is
   emitted. The battle scene pushes BATTLE in `_ready` and releases in `_exit_tree`; battle input
   is processed only when `InputMode.current() == BATTLE`.
2. **PauseLock shared pause tokens** (`scripts/logic/pause_lock.gd`): `acquire(tree) -> int` records
   an owner and pauses; `release(tree, token)` drops it and sets
   `tree.paused = not owners.is_empty()`; double/unknown release is harmless; `held()`; `reset()` for
   tests. Used by the pause menu, safe-spot menu, bag, party menu and build mode.
3. **Hand-off freeze before the router owns it**: `DungeonField._begin_handoff()` disables Humaid's
   input, clears move input, stops every field enemy's physics, and supersedes any travel owner.
   The safe-spot menu emits `town_requested` BEFORE closing so the dungeon is frozen during the fade.
   `_end_handoff()` (refusal or `transition_failed`) restores control and releases the engaged enemy.
4. **Travel ownership** (`DungeonField`): `begin_travel(owner) -> bool` succeeds only if not
   `is_busy()`; it disables Humaid's input. `end_travel(owner)` gives control back only if that owner
   still holds it, and re-enables input only if no hand-off is active.
   `is_busy() = _handoff or _travel_owner != null or SceneRouter.is_transitioning()`.
   Ladders (`ladder_climb.gd`) and pocket-room doors (`pocket_room.gd`) use it; while busy, field
   input, the pause menu and enemy contacts (released) are refused, and the fall guard is off.
5. **The bag's predicate** (`InventoryScreen`): `can_open: Callable` set by the owning scene.
   `may_open()` requires `InputMode.is_explore()`, tree not paused, no router transition, and
   `can_open.call()` true. `DungeonField.can_open_bag()` = `not is_busy() and not _any_menu_open()`;
   Layer 1 also requires no build placement. On open the bag takes a PauseLock token and a MENU
   token, and releases mouse capture.

### Architecture Diagram
```
 InputMode stack:  [ {1, BATTLE}, {2, MENU} ]   release(1) → [ {2, MENU} ] → release(2) → EXPLORE
 PauseLock owners: { pause_menu, safe_spot_menu }  → paused until both released
 Humaid control:   hand-off (battle/town)  >  travel owner (ladder | room door)  >  free exploration
                   is_busy() = hand-off | travel | SceneRouter.is_transitioning()
 Bag:              may_open() = explore ∧ ¬paused ∧ ¬transitioning ∧ can_open()
```

### Key Interfaces
```gdscript
# InputMode (autoload)
signal changed(mode: StringName)
func push(mode: StringName) -> int
func release(token: int) -> void
func current() -> StringName
func is_explore() -> bool
# PauseLock (static)
static func acquire(tree: SceneTree) -> int
static func release(tree: SceneTree, token: int) -> void
static func held() -> bool
# DungeonField
func begin_travel(owner: Object) -> bool
func end_travel(owner: Object) -> void
func is_busy() -> bool
func can_open_bag() -> bool
# InventoryScreen
var can_open: Callable
func may_open() -> bool
```

### Implementation Guidelines
- A modal must push an InputMode token and, if it pauses, acquire a PauseLock token, and must
  release exactly those tokens on close and in teardown.
- Code must never set `SceneTree.paused` directly outside `PauseLock`.
- Code must never pop the InputMode stack by position.
- Anything that moves Humaid outside normal walking must use `begin_travel`/`end_travel` and handle refusal.
- A scene must freeze the field (`_begin_handoff`) before asking SceneRouter for a hand-off.
- A scene that owns a bag must set `can_open`, and subclasses with extra menus must report them via `_any_menu_open()`.

## Alternatives Considered

### Alternative 1: Plain push/pop mode stack
- **Description**: `push(mode)` / `pop()` from the top.
- **Cons**: Out-of-order teardown popped the wrong entry and stranded a mode (M05 review #7, reproduced).
- **Rejection Reason**: Owners cannot identify their own entry.

### Alternative 2: Each menu sets `SceneTree.paused` itself
- **Description**: Open pauses, close unpauses.
- **Cons**: Closing one menu unpaused the tree under another (M06 review #3).
- **Rejection Reason**: Pause is shared state and needs shared ownership.

### Alternative 3: Movers (ladders, room doors) disable input independently
- **Description**: Each mover toggles `input_enabled` on its own.
- **Cons**: A ladder finishing during a hand-off re-enabled input mid-fade; fades overlapped (M08 review #3).
- **Rejection Reason**: Needs one owner and a hand-off that supersedes it.

### Alternative 4: Bag checks only the global input mode
- **Description**: Open the bag whenever the mode is EXPLORE.
- **Cons**: The bag took pause/input during a hand-off or travel (M09 review #6, reproduced).
- **Rejection Reason**: Only the owning scene knows whether it is in free control.

## Consequences

### Positive
- Teardown order no longer matters; double release is harmless.
- Pause is correct with any number of stacked modals.
- Hand-offs always win over movers; refused contacts don't start battles.

### Negative
- Every modal/mover must follow the token discipline; forgetting to release leaves the game paused or locked.
- `PauseLock` is static global state; tests must call `reset()`.

### Neutral
- Battle and menus share the `ui_*` action set; the mode decides who reads it.

## Risks
- A leaked token keeps the tree paused — mitigation: release in `_exit_tree`; idempotent release; tests.
- New scenes outside `DungeonField` (town) have no travel ownership — mitigation: unspecified in code; extend when town movers appear.

## GDD Requirements Addressed

| GDD System | Requirement | How This ADR Addresses It |
|------------|-------------|--------------------------|
| combat.md | R4: battle commands via menus; battle actions must not also trigger exploration (M05 carried-over M03 #7) | InputMode BATTLE mode; battle input only when BATTLE is current |
| combat.md | R10/R13: no double-triggered battles; field frozen during the hand-off | `_begin_handoff`, `is_busy()`, contacts released while busy |
| combat.md | R12: safe-spot menu Rest · Save · Go back to town | PauseLock shared with the pause menu; `town_requested` before close |
| combat.md | R8: date cakes come from the one bag | Bag opens only in free control (`can_open`), never during a hand-off |

## Performance Implications
- **CPU / Memory / Load Time**: negligible. **Network**: n/a.

## Migration Plan
Already implemented. **Rollback plan**: not applicable; reverting would reintroduce the review bugs.

## Validation Criteria
`tests/autoload/test_input_mode.gd` (push/release, out-of-order release, idempotent release, Humaid
ignores movement outside explore); `tests/battle/test_battle_transitions.gd::test_freeing_battle_mid_animation_under_a_menu_restores_exploration`;
`tests/logic/test_party_vitals.gd::test_pause_lock_needs_every_owner_to_release`;
`tests/dungeon/test_test_room.gd::test_going_to_town_freezes_the_dungeon_before_the_menu_closes`;
`tests/dungeon/test_m08_review.gd::test_room_fade_blocks_pause_and_contacts`;
`tests/main/test_inventory_screen.gd` (bag doesn't open over another menu, stays shut while its scene is busy);
gate `bash tools/check.sh` green.

## Related
- ADR-0001 (SceneRouter one-transition rule)
- `design/gdd/combat.md`
- `docs/reviews/M05_codex_review.md`, `M06_codex_review.md`, `M08_codex_review.md`, `M09_codex_review.md`
- Code: `scripts/autoload/input_mode.gd`, `scripts/logic/pause_lock.gd`, `scripts/dungeon/dungeon_field.gd`, `scripts/dungeon/ladder_climb.gd`, `scripts/dungeon/pocket_room.gd`, `scripts/ui/inventory_screen.gd`, `scripts/ui/pause_menu.gd`, `scripts/ui/safe_spot_menu.gd`
