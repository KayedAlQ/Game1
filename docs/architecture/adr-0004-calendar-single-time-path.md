# ADR-0004: Calendar — one time path, latched missed moon, vetted weekly checkpoints

## Status

Accepted

> Reverse-documented on 2026-12-02 from code that shipped in M07 and passed Kayed's playtest and the
> M07 Codex review (`docs/PROGRESS.md`). Recorded as Accepted because the decision is already built
> and approved in play; Kayed may move it back to Proposed.

## Date

2026-12-02

## Last Verified

2026-12-02

## Decision Makers

Kayed (creative director: missed moon = game over + rewind; same-evening return from the Well);
Claude (lead developer: the time path and checkpoint rules, after the M07 Codex review).

## Summary

The calendar (`Calendar` autoload) must change time, detect a missed full-moon deadline, end the
game and rewind to a weekly checkpoint without ever running gameplay on a failed day or rewinding to a
broken or wrong checkpoint. Every change of time goes through one private method, `_move_to`, which
decides the deadline before any signal, latches a miss, leaves through `SceneRouter.force_to`, and
writes/offers checkpoints only after vetting them with `SaveService.peek`.

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7.2 (Compatibility renderer) |
| **Domain** | Core |
| **Layer** | Core |
| **Knowledge Risk** | LOW — only core GDScript/Node APIs that predate 4.4 are used (see list below) |
| **References Consulted** | `docs/engine-reference/godot/VERSION.md` |
| **Post-Cutoff APIs Used** | None |
| **Verification Required** | None beyond the existing GUT tests (listed under Validation Criteria) |

APIs used by this decision: `Node` autoload with `signal`/`emit`; `await` on a signal
(`SceneRouter.transition_finished`); `Resource` with `@export` (`ChapterDef`, `PackedInt32Array`);
`load()`; `Tween.kill()` / `is_valid()` (inside `SceneRouter.force_to`); `FileAccess.file_exists`
(inside `SaveService.peek`); `fposmod`, `cos`, `TAU`, `maxi`; `Error` codes `OK`, `ERR_BUSY`,
`ERR_FILE_NOT_FOUND`, `ERR_UNAVAILABLE`; `CanvasLayer`/`Control._draw` with `draw_circle` and
`draw_colored_polygon` (HUD).

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | `adr-0001-scene-router-battle-handoff.md` (one transition at a time, `is_transitioning`, `transition_finished`, `resume_saved`, and the `force_to` exception); `adr-0003-save-schema-and-migrations.md` (`calendar` key, schema v6 `chapter`, `SaveService.peek`/`load` candidates, `state_loaded`) |
| **Enables** | Surges on the calendar (M19), night effects (M15), day loop (M14), chapter content (M26+) — all must hook `day_advanced`/`slot_changed` and never write the calendar directly |
| **Blocks** | None |
| **Ordering Note** | Written in parallel with ADR-0001 and ADR-0003; referenced by filename |

## Context

### Problem Statement
GDD §5 (Kayed): a missed moon deadline is a game over, then a rewind to about a week before the moon;
lost battles also rewind to the week's start (DECISIONS 2026-12-02). Time changes come from several
places (sleep, slot spending, return from the Well, montage skips, a debug jump). The M07 Codex review
(`docs/reviews/M07_codex_review.md`) reproduced these faults in the first build:
- #5: sleep and montage emitted signals in different orders, and listeners ran before the deadline was
  checked (gameplay ran on a day that was already lost).
- #4: a montage saved the last day, not the week boundary; a skip into a miss saved nothing.
- #3: a missed moon could fire again; it cleared unrelated hand-offs; the game-over reason lingered.
- #2: slot 0 could hold an unusable or unrelated checkpoint, and the offer checked only the primary file.
- #1: rewind reported OK without getting the player back when the router was busy.
- #6: the dungeon checkpointed the entrance before restoring the saved position.
- #7: an unknown chapter id produced two chapter identities.

### Constraints
- Time state lives in `GameState.data["calendar"]` (saved); the rules are pure (`CalendarRules`).
- `SceneRouter` allows one transition at a time (ADR-0001); a game over must still win over a pending
  battle hand-off.
- A save may come from the primary file, a staged file or the backup (ADR-0003).
- Kayed: saving only at safe spots; the weekly checkpoint is an automatic rewind point (slot 0).

### Requirements
- One signal order for every kind of time change; no gameplay signal on a missed day.
- A missed moon happens once and freezes time until a rewind or load.
- The checkpoint offered is exactly what a load would apply, belongs to the current chapter and is not
  already overdue.
- Rewind validates everything before touching live state.

## Decision

1. **One path.** Every change of time calls `Calendar._move_to(new_day, new_slot)`:
   1. return false if a missed moon is latched;
   2. same day and slot → return true, emit nothing;
   3. write day/slot; **if the day changed, decide the deadline first**
      (`CalendarRules.deadline_missed(day, moon_day, done)` = `not done and day > moon_day`); a miss calls
      `_miss_moon()` and returns false with no gameplay signal;
   4. otherwise emit `EventBus.day_advanced(day)` (if the day changed), then `EventBus.slot_changed(slot)`;
   5. if the new day is a week start (`(day - 1) % 7 == 0`), `autosave()` (if eligible).
   `advance_slot`, `advance_day`/`sleep`, `return_from_dungeon`, `spend`, `skip_days` (one day at a time)
   and `debug_jump_to` all go through it.
2. **Latched miss.** `_miss_moon` sets `_failed`, sets the reason `&"moon"`, emits `moon_missed` once and,
   unless `route_game_over` is off (tests, calendar sandbox), calls `SceneRouter.force_to(game_over.tscn)`.
   `_failed` clears only on `EventBus.state_loaded`, a successful `rewind`, or `clear_failure` (tests,
   leaving the sandbox). `can_do` refuses everything while latched.
3. **Terminal transition.** `SceneRouter.force_to` is the one exception to "one transition at a time": it
   kills any running fade tween, clears the busy flag and any pending battle/return hand-off, then fades to
   the game-over scene (ADR-0001).
4. **Reason consumed.** The battle sets `&"defeat"` on a field defeat; the game-over scene reads it once with
   `take_game_over_reason()`.
5. **Vetted checkpoints.** Write: `can_checkpoint()` refuses when the moon is latched, overdue, or a scene
   transition is in flight (`autosave` → `ERR_UNAVAILABLE`). `ensure_rewind_point()` (called by field scenes
   after placing Humaid) waits for `transition_finished` and writes only if no usable checkpoint exists.
   Offer: `rewind_point()` = `SaveService.peek(0)` (primary → staged → backup, what `load` would apply),
   accepted only if its `calendar.chapter` is the current chapter and it is not overdue.
6. **Rewind.** `rewind(go_there := true)`: `ERR_BUSY` if the router is transitioning, `ERR_FILE_NOT_FOUND`
   if no valid rewind point, the load error if `SaveService.load(0)` fails — none of these touch live state.
   On OK: clear latch and reason, then `SceneRouter.resume_saved()` to the checkpoint's scene and position.
7. **Chapter registry.** `Chapters.PATHS` lists valid ids; the schema accepts only those; the deadline and
   the `moon_done_<id>` flag both use the registry id.

### Architecture Diagram
```
 sleep / advance_slot / spend / return_from_dungeon / skip_days(1 day at a time) / debug_jump_to
                                   │
                                   ▼
                          Calendar._move_to(day, slot)
                 latched? ──yes──► false
                 same?    ──yes──► true (no signal)
                 write GameState.calendar
                 day changed & deadline_missed? ──yes──► _miss_moon: latch, moon_missed,
                                   │                      SceneRouter.force_to(game_over)
                                   ▼ no                              │
                 day_advanced(day) → slot_changed(slot)             ▼
                 week start? → autosave() if can_checkpoint()   game_over.gd
                                                                take_game_over_reason()
                                                                "Wake at the start of the week"
                                                                   → Calendar.rewind()
                                                                     router free? peek(0) valid,
                                                                     same chapter, not overdue?
                                                                     → SaveService.load(0)
                                                                     → SceneRouter.resume_saved()
```

### Key Interfaces
- `Calendar`: `day()`, `slot()`, `chapter_id()`, `chapter()`, `current() -> Dictionary`, `days_until_moon()`,
  `is_summer()`, `has_failed()`, `can_do(activity) -> String`, `spend(activity) -> String`,
  `advance_slot() -> bool`, `advance_day() -> bool`, `sleep() -> bool`, `return_from_dungeon()`,
  `skip_days(n, reason)`, `debug_jump_to(day)`, `mark_moon_done()`, `is_moon_done()`,
  `set_game_over_reason(reason)`, `take_game_over_reason()`, `can_checkpoint() -> String`,
  `autosave() -> Error`, `rewind_point() -> Dictionary`, `has_rewind_point()`, `ensure_rewind_point()`,
  `rewind(go_there := true) -> Error`, `clear_failure()`; signal `moon_missed(chapter_id)`;
  `route_game_over: bool`.
- `EventBus.day_advanced(day: int)`, `EventBus.slot_changed(slot: StringName)`.
- `SceneRouter.force_to(scene_path) -> bool`; `SaveService.peek(slot) -> Dictionary`.

### Implementation Guidelines
- Code must never write `GameState.data["calendar"]` day/slot directly outside `Calendar._move_to`
  (loads and migrations excepted).
- New time sources must call an existing `Calendar` entry point; multi-day skips must step one day at a time.
- Listeners must not assume `day_advanced` fires on a missed day; it never does.
- A new game-over route must use `SceneRouter.force_to`; ordinary navigation must never use it.
- A checkpoint must only be offered through `rewind_point()`; never read slot 0's primary file directly.
- Field scenes must call `Calendar.ensure_rewind_point()` only after the player is placed.

## Alternatives Considered

From `docs/reviews/M07_codex_review.md` (the first M07 build) and the fixes chosen there.

### Alternative 1: Each entry point changes time and emits its own signals (first build)
- **Description**: sleep, slot advance and montage each wrote the calendar and emitted signals.
- **Pros**: simple, local code.
- **Cons**: different signal orders; listeners ran before the deadline check (review #5).
- **Rejection Reason**: reproduced ordering and missed-day bugs.

### Alternative 2: Montage jumps n days at once and saves at the end (first build)
- **Description**: `skip_days` set the final day directly.
- **Cons**: the checkpoint was the last day, not the week boundary; a skip into a miss saved nothing (review #4).
- **Rejection Reason**: wrong rewind point.

### Alternative 3: Re-check the deadline on every move without a latch (first build)
- **Description**: the miss was not remembered; it could fire again, and the game-over route cleared
  unrelated hand-offs implicitly; the reason lingered.
- **Rejection Reason**: repeatable game over and side effects (review #3). Replaced by the latch and an
  explicit terminal `force_to`.

### Alternative 4: Offer slot 0 if its primary file exists (first build)
- **Description**: the game-over offer checked only the primary file.
- **Cons**: could offer an unusable, overdue or other-chapter checkpoint (review #2); rewind reported OK when
  the router was busy (review #1).
- **Rejection Reason**: `SaveService.peek` + chapter/overdue checks + router check before loading.

## Consequences

### Positive
- One predictable signal order for sleep, montage, slot steps and return from the Well.
- No gameplay runs on a lost day; the miss is reported once.
- The rewind cannot land on an overdue, foreign-chapter or unreadable checkpoint, and never half-applies.
- A pending battle hand-off cannot block the game over.

### Negative
- `skip_days` costs one `_move_to` (and its signals) per day.
- `force_to` is a second, privileged route through the router that must stay limited to terminal screens.
- Checkpoints are written only on week starts (and on first arrival), so a rewind may land only a few days
  before the moon (chapter 1: day 43 for a moon on day 45).

### Neutral
- The latch lives in memory, not in the save; a load clears it.
- Tests and the calendar sandbox switch routing off with `route_game_over`.

## Risks
- A future system that writes the calendar directly would bypass the deadline. Mitigation: the
  Implementation Guidelines rule and the signal-order tests.
- `ensure_rewind_point` may write a mid-week checkpoint when slot 0 is unusable. Mitigation: unspecified;
  listed as an open question in `design/gdd/calendar.md`.

## GDD Requirements Addressed

| GDD System | Requirement | How This ADR Addresses It |
|------------|-------------|--------------------------|
| calendar.md | Missed moon deadline = game over, then rewind (GDD §5, Kayed) | Deadline decided first in `_move_to`; latched miss; `force_to` game over; `rewind()` |
| calendar.md | Autosave at the start of each in-game week as the rewind point (GDD §5 proposal; M07) | Week-start `autosave()` in `_move_to`; `can_checkpoint`; `ensure_rewind_point` |
| calendar.md | Lost battles also rewind to the week's start (DECISIONS 2026-12-02) | Reason `&"defeat"`, same game-over scene and `rewind()` |
| calendar.md | Return from the Well = evening of the same day; sleep = next morning (Kayed, 2026-12-02) | `return_from_dungeon` and `sleep` both go through `_move_to` |
| calendar.md | Montage skips ("a week of building passes…", GDD §7b) | `skip_days` steps one day at a time through `_move_to` |

## Performance Implications
- **CPU**: negligible; one dictionary write and up to two signals per slot/day.
- **Memory**: negligible.
- **Load Time**: `peek(0)` decodes slot 0 when the game-over scene opens and when field scenes enter.
- **Network**: none.

## Migration Plan
Already implemented (M07 and its review fixes). Save schema v6 adds `calendar.chapter` (ADR-0003).

**Rollback plan**: none planned; reverting would reintroduce review findings #1–#7.

## Validation Criteria
`tests/autoload/test_calendar.gd`: `test_one_signal_order_for_every_day_change`,
`test_deadline_is_decided_before_listeners_hear_the_new_day`, `test_missed_moon_is_latched_and_fires_once`,
`test_overdue_state_is_never_checkpointed`, `test_skip_that_misses_the_moon_keeps_the_last_week_boundary`,
`test_wrong_chapter_or_overdue_checkpoint_is_not_offered`, `test_backup_only_checkpoint_is_used`,
`test_rewind_refuses_while_the_router_is_busy_and_changes_nothing`,
`test_rewind_without_a_valid_checkpoint_changes_nothing`,
`test_missed_moon_supersedes_a_pending_handoff_with_game_over`,
`test_missing_the_moon_triggers_game_over_and_rewind_restores_the_week`;
`tests/main/test_calendar_scenes.gd::test_game_over_reason_is_consumed_on_arrival`;
`tests/dungeon/test_test_room.gd::test_checkpoint_records_the_restored_position_not_the_entrance`.

## Related
- `adr-0001-scene-router-battle-handoff.md`, `adr-0003-save-schema-and-migrations.md` (depends on)
- `design/gdd/calendar.md`; `docs/milestones/M07_calendar.md`; `docs/reviews/M07_codex_review.md`
- Code: `scripts/autoload/calendar.gd`, `scripts/logic/calendar_rules.gd`, `scripts/logic/chapters.gd`,
  `scripts/main/game_over.gd`, `scripts/autoload/scene_router.gd`, `scripts/autoload/save_service.gd`
