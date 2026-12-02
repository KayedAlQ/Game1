# ADR-0001: SceneRouter owns one transition at a time and pairs battles with return points by token

## Status

Accepted

> Already built (M06, hardened in the M06 and M07 Codex reviews). Recorded after the fact on
> 2026-12-02 when the project adopted the studio framework; this ADR describes the code as it is.

## Date

2026-12-02

## Last Verified

2026-12-02 (against `scripts/autoload/scene_router.gd` and its tests at M09)

## Decision Makers

Kayed (creative director, approved the milestones and playtests); Claude (lead developer, built
and fixed); Codex review findings M06 #1, #2, #5 and M07 #3 forced the shape.

## Summary

Field → battle → field hand-offs, loads and the game-over screen all change scenes through one
autoload, and overlapping requests used to redirect or double a transition (a load during the
battle fade still entered battle). Decided: `SceneRouter` owns exactly ONE transition at a time and
refuses others; each battle gets a token from `start_battle()` that `finish_battle(result, token)`
must present; a failed change rolls the hand-off back (`transition_failed`); `resume_saved()` falls
back to town for unusable saves; `force_to()` is the one explicit terminal override.

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7.2 (Compatibility renderer, OpenGL 3.3) |
| **Domain** | Core (scene management) |
| **Layer** | Foundation |
| **Knowledge Risk** | LOW — only long-standing Godot 4.x APIs are used |
| **References Consulted** | `docs/engine-reference/godot/VERSION.md`, `docs/engine-reference/godot/modules/animation.md` (Tween notes) |
| **Post-Cutoff APIs Used** | None |
| **Verification Required** | Real fade tweens run under the one-transition rule (`simulate_fades`); a full scene change is exercised by the smoke scenes, not GUT (changing scenes would replace GUT's own scene) |

Engine APIs actually used by the decision (`scripts/autoload/scene_router.gd`):
`SceneTree.change_scene_to_file()`, `ResourceLoader.exists()`, `Node.create_tween()`,
`Tween.tween_property()` / `tween_callback()` / `kill()` / `is_valid()`, `CanvasLayer` + `ColorRect`
(fade overlay, `layer = 120`, `MOUSE_FILTER_IGNORE`), `Node.PROCESS_MODE_ALWAYS` (fades run while
the tree is paused), `error_string()`, `push_warning()` / `push_error()`, custom signals.

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | None |
| **Enables** | ADR-0002 (field scenes block input/menus while `is_transitioning()`; the bag's `may_open()` checks it) |
| **Blocks** | None (already built) |
| **Ordering Note** | Calendar rewind (M07) relies on `resume_saved()` and `force_to()`; any new scene-changing feature must go through this router |

## Context

### Problem Statement
A field battle needs a return point (scene, Humaid's position and yaw, the engaged enemy's id) and
a battle setup (encounter, opening) to survive a scene change in both directions. Loads, "go back
to town", ladders/room doors and the calendar's game over also change scenes. Without a single
owner, requests race each other.

### Current State (before the decision; the bugs that forced it)
- **M06 review #1 (high, reproduced):** `fade_to` while already fading called `go_to` at once and
  the old tween still fired — loading during the battle fade still entered battle; input was live
  during the fade.
- **M06 review #2 (medium):** battle setup and return data could be overwritten by a second
  request; a failed scene change left the hand-off populated, so a later scene could consume a
  stale return point.
- **M06 review #5 (high, reproduced):** a save could "load" with an unusable destination (unknown
  or battle scene, old save without a position).
- **M07 review #3 (medium):** the missed-moon game over needed to cancel whatever was in flight on
  purpose, which the one-transition rule would otherwise refuse.

### Constraints
- Autoload (`SceneRouter`) because the hand-off must outlive both scenes.
- Tests cannot change GUT's scene: `navigate = false` records destinations without changing scenes.
- Fades must keep running while the tree is paused (menus hold `PauseLock`).

### Requirements
- No double-triggered battles; return to the same position; beaten enemies stay gone (M06 acceptance).
- A battle result can only be applied to the hand-off it belongs to.
- A failed transition must give control back to the scene that asked.

## Decision

1. **One transition at a time.** `_busy` is set for the whole fade-out → change → fade-in.
   `fade_to()` returns `false` while busy (never redirects or doubles); `start_battle()` returns `0`;
   `resume_saved()` returns `&"busy"`. `is_transitioning()` exposes the state so scenes and menus
   block input and refuse Load meanwhile.
2. **Battle tokens.** `start_battle(encounter, opening, enemy_id, return_scene, position, yaw) -> int`
   is refused (0) while busy or while a battle hand-off is pending; otherwise it stores the same
   token in `_pending_battle` and `_pending_return` and fades to the battle scene. The battle scene
   calls `take_pending_battle()` on ready (consumed) and later
   `finish_battle(result, token) -> bool`; a stale or unknown token is ignored with a warning.
   Victory → `WorldState.mark_defeated(scene, enemy_id)` (skipped for room fights with an empty id)
   and fade back to the field scene; defeat → return cleared, fade to the game-over scene.
3. **Return point consumed once.** The field scene calls `take_return(scene_file_path)` on ready;
   it returns `{}` unless the pending return is for that scene, and clears it when taken.
4. **Rollback on failure.** If `go_to()` fails inside a transition, both hand-off records are
   cleared and `transition_failed(scene_path)` is emitted; `DungeonField` ends its hand-off freeze,
   releases the engaged enemy and shows "Couldn't leave this area." `transition_finished(scene_path)`
   fires when the fade-in completes (Calendar waits on it before writing its checkpoint).
5. **Resume fallback.** `resume_saved()` accepts only a known field scene (`FIELD_SCENES` and the
   file exists) with a 3-element position → `&"resumed"` via a return hand-off flagged `loaded`.
   Anything else → `&"fallback"`: fade to `TOWN_SCENE`.
6. **`force_to(scene_path)`** — the single exception: kills any running transition, clears
   `_busy` and both hand-offs, then `fade_to()`. Used only for terminal transitions
   (`Calendar._miss_moon()` → game over).

### Architecture Diagram
```
 DungeonField ──engaged──► _begin_handoff() (freeze) ──► SceneRouter.start_battle(...) ─► token
       ▲                                                     │ busy? pending? → 0 → _end_handoff()
       │ take_return(path) on ready                          ▼
       │                                   fade out ─► change_scene(battle.tscn) ─► fade in
       │                                                     │
       │                                BattleController._ready: take_pending_battle()
       │                                                     │ … battle …
       │                          finish_battle(result, token)  (wrong token → ignored)
       │                         victory: mark_defeated, fade_to(field)   defeat: fade_to(game_over)
       └─────────────────────────────────────────────────────┘
 failure anywhere in go_to → clear hand-off + transition_failed → field gives control back
 Calendar (moon missed) → force_to(game_over): cancels everything in flight
```

### Key Interfaces
```gdscript
signal transition_failed(scene_path: String)
signal transition_finished(scene_path: String)
func is_transitioning() -> bool
func fade_to(scene_path: String) -> bool
func force_to(scene_path: String) -> bool
func start_battle(encounter: EncounterDef, opening: StringName, enemy_id: StringName,
        return_scene: String, position: Vector3, yaw: float) -> int   # 0 = refused
func take_pending_battle() -> Dictionary
func finish_battle(result: Dictionary, token: int) -> bool
func take_return(scene_path: String) -> Dictionary
func resume_saved() -> StringName   # &"resumed" | &"fallback" | &"busy"
func is_field_scene(scene_path: String) -> bool
```

### Implementation Guidelines
- Every scene change must go through `SceneRouter` (`fade_to`, `start_battle`, `resume_saved`,
  `force_to`); scenes must never call `change_scene_to_file` themselves.
- Callers must handle refusal: `start_battle() == 0` or `fade_to() == false` must give control back.
- `finish_battle` must always be passed the token from the matching `take_pending_battle()`.
- `force_to` must only be used for terminal transitions (game over); never to "win" a race.
- A scene a save may point at must be added to `FIELD_SCENES`.
- Scenes must freeze field input and enemies before requesting a hand-off, and unfreeze on
  `transition_failed`.

## Alternatives Considered

### Alternative 1: Last request wins (the original M06 behaviour)
- **Description**: `fade_to` during a fade changes scene immediately; the newest request redirects the transition.
- **Pros**: Simple; responsive.
- **Cons**: The old tween still fires; a load during the battle fade still entered battle (M06 review #1, reproduced).
- **Rejection Reason**: Produced double transitions and live input mid-fade.

### Alternative 2: Untokened hand-off dictionaries
- **Description**: One pending battle and one return point, overwritten by each `start_battle`; `finish_battle(result)` applies to whatever is pending.
- **Pros**: Fewer moving parts.
- **Cons**: A second request overwrote setup/return; a stale battle could finish into a hand-off replaced by a load; a failed change left data behind (M06 review #2).
- **Rejection Reason**: No way to tell which battle a result belongs to.

### Alternative 3: Trust the saved scene path on load
- **Description**: `resume_saved` goes wherever the save says.
- **Cons**: Unknown/battle scenes or saves without a position "loaded" into an unusable state (M06 review #5, reproduced).
- **Rejection Reason**: Saves are untrusted input; fallback to town is always safe.

### Alternative 4: Use `clear_handoff()` for game over
- **Description**: Reuse the test reset to cancel state before the game-over fade.
- **Cons**: Clears unrelated hand-offs silently and is a test hook (M07 review #3).
- **Rejection Reason**: An explicit, named terminal transition (`force_to`) states intent.

## Consequences

### Positive
- No double battles or double fades; overlapping requests are refused visibly (return values).
- A battle result can only land on its own return point.
- Failed changes leave the game controllable.
- Old or corrupt saves land in town instead of a broken scene.

### Negative
- Callers must handle refusals; a refused request is dropped, not queued.
- `force_to` is a deliberate hole in the rule; misuse would reintroduce races.
- `FIELD_SCENES` is a hand-maintained list.

### Neutral
- Tests use `navigate = false` and `simulate_fades = true` instead of real scene changes.

## Risks
- A new scene that changes scenes directly bypasses the rule — mitigation: guideline above; code review.
- A new field scene missing from `FIELD_SCENES` makes its saves fall back to town — mitigation: resume tests.

## GDD Requirements Addressed

| GDD System | Requirement | How This ADR Addresses It |
|------------|-------------|--------------------------|
| combat.md | R10/R13: field strike or contact starts a battle with an opening; return to the same spot; beaten enemies stay gone; no double-triggered battles (M06 acceptance) | `start_battle` stores opening + return point under one token; victory marks the enemy defeated; one transition at a time |
| combat.md | R8: defeat → game over → rewind to the week's start | `finish_battle` defeat path → game-over scene; Calendar's rewind uses `resume_saved()` |
| combat.md | R13: Humaid returns where he stood, briefly invulnerable | `take_return(scene)` hands back position + yaw once; `DungeonField` applies invulnerability |
| GDD §5 Calendar (no studio GDD yet) | Missing the moon ends the run | `force_to` terminal transition |

## Performance Implications
- **CPU**: negligible (one tween per transition).
- **Memory**: one full-screen `ColorRect`.
- **Load Time**: adds 2 × `FADE_TIME` (0.25 s) per transition.
- **Network**: n/a.

## Migration Plan
Already implemented. **Rollback plan**: not applicable; reverting would reintroduce the M06 review bugs.

## Validation Criteria
`tests/autoload/test_scene_router_battle.gd` (records return point and setup; victory marks
defeated; defeat doesn't; return consumed once; other scenes ignored; load during battle fade
refused with real fades; wrong token ignored; stale battle after a load ignored; resume fallback;
valid resume; failed scene change rolls back), `tests/autoload/test_scene_router.gd`,
`tests/dungeon/test_test_room.gd::test_refused_battle_gives_control_back`; gate `bash tools/check.sh` green.

## Related
- ADR-0002 (input and pause ownership during hand-offs)
- `design/gdd/combat.md`
- `docs/reviews/M06_codex_review.md`, `docs/reviews/M07_codex_review.md`
- Code: `scripts/autoload/scene_router.gd`, `scripts/dungeon/dungeon_field.gd`, `scripts/battle/battle_controller.gd`, `scripts/autoload/calendar.gd`, `scripts/main/game_over.gd`
