# Calendar & Time — Design Document

## Changes 2026-12-03

Kayed decided these today (DECISIONS 2026-12-03, "Daily rhythm", "Chapter 1 moon", "Dungeon"). Where the
code still does the old thing, the change is marked **Decided 2026-12-03 — code change pending** below. **All of these were built on 2026-12-03** (gate green, 371 tests).

- **Delves start in the morning only.** A trip down the Well can no longer start in the afternoon (the code
  still allows it). Built 2026-12-03.
- **Chapter 1's moon stays day 45 (15 Oct).** The M26 prologue line "moon in 10 days" is wrong and will be
  fixed to match; the code is already right. Open question closed.
- **Rewind stays at the start of the current week** (7-day blocks; for chapter 1 the last one is day 43).
  This is what the code already does; open question closed.
- Context (not this system's code yet): Kayed also set the day's rhythm — the town is the menu, evening =
  majlis or one town task, night = day summary then sleep, a week summary on day 7.

---
**Status**: Implemented (M07)
**Source**: `scripts/logic/calendar_rules.gd`, `scripts/autoload/calendar.gd`, `scripts/data/chapter_def.gd`,
`data/chapters/chapter_1.tres`, `scripts/logic/chapters.gd`, `scripts/ui/calendar_hud.gd`,
`scripts/main/game_over.gd`, `scripts/logic/world_state.gd` (salvage weekly refill)
**Design sources**: `docs/design/GDD.md` §5 Calendar & time, §7b, §8 Core loop; `docs/design/DECISIONS.md`
(2026-12-01 rests, 2026-12-02 calendar, enemy respawn, inventory/salvage); `docs/milestones/M07_calendar.md`;
`docs/reviews/M07_codex_review.md`
**Date**: 2026-12-02
**Verified By**: pending review (Kayed)
**Implementation Status**: Partially implemented — the clock, the first chapter's moon deadline, game over
and rewind are built; surges, later chapters, night effects and the real day loop are not (see each section).
---

> **Reverse-Documentation Notice**
>
> This document was written **after** the implementation existed. It records what the code does and
> what Kayed decided. Where the docs and the code differ, the code is described and the difference is
> listed under Open Questions. Kayed's decisions (`DECISIONS.md`) override older docs and are stated
> here as rules.

---

## Summary

The calendar gives every in-game day four slots (Morning, Afternoon, Evening, Night) and puts a
chapter's full-moon deadline on it. Missing the moon is a game over that rewinds the player to the
weekly checkpoint written at the start of the current in-game week. It exists so that "every slot is
a choice: go deeper (moon), build (surge), or bond (evening)" (GDD §8).

---

## Overview

**Purpose**: Time is the pressure of the core loop (GDD §8). The calendar turns the player's choices
(go down the Well, work in town, sit in the majlis, sleep) into spent slots and passing days, and sets
the dungeon deadline (the full moon) that ends a chapter's clock.

**Scope (built, M07)**:
- Absolute day count (day 1 = 1 September), date labels, 7-day weeks, summer months.
- Four daily slots and which activities may start in which slot; slot costs for town activities.
- Chapter definitions as data (`ChapterDef`), a chapter registry (`Chapters`), chapter 1 "The Ruin".
- Full-moon deadline, a latched missed-moon failure, the game-over scene and the rewind.
- Weekly checkpoint in save slot 0 (`SaveService.AUTOSAVE_SLOT`) and its validity rules.
- Return from the Well = long rest + evening of the same day; sleeping = next morning.
- Montage skip stub (`Calendar.skip_days`).
- Calendar HUD (date, slot, week, summer tag, moon phase icon, countdown).
- Weekly refill of dungeon salvage (owned by `WorldState`, clocked by `CalendarRules.week_of`).

**Out of scope / not yet built**:
- Withering surges (the town clock): `ChapterDef.surge_days` is data only. Not yet built (M19).
- Night effects (Echo drains, Obaid recovers). Not yet built (M15).
- Chapters after chapter 1 and the prologue's place on the calendar. Not yet built (M26, M29+).
- The real day loop (morning choice menu, night summary). Not yet built (M14).
- Town work and the majlis spending slots in the real game (only the calendar test scene calls
  `Calendar.spend`). Not yet built (M10 building, M13 majlis).
- Marking the moon's task done in play (only the calendar test sets the flag). Not yet built (M28).
- The "short, chilling scene of Maitha lost" on game over; text stands in for it. Not yet built (M23+).
- Free-day budget and automatic montages (`ChapterDef.free_days` is data only). Not yet built.

**Design Intent**:
- Make every slot a choice between the moon (dungeon), the surge (town) and bonds (evening) (GDD §8).
- A missed moon is a real failure (game over), but never a lost save: the player wakes at the start
  of the week (GDD §5, Kayed).
- A trip down the Well costs the day's working slots but keeps the evening for the majlis
  (Kayed confirmed, 2026-12-02).

---

## Player Fantasy

`[inferred — confirm]` Living through a season in Al-Nadra under a moon that keeps filling. The
player should feel the days as a budget: a morning in the Well is a morning not spent building, and
the moon icon in the corner grows a little each night. Near the deadline the countdown turns red and
the pressure rises; missing it is chilling ("The Well takes what it holds.") but the player is not
punished with lost hours, they wake at the start of the week and try again with what they now know.
The evening always belongs to people: even after a full day below, the majlis is still open.

---

## Detailed Rules

### Rules set by Kayed (and Claude's calls Kayed confirmed or may override)

1. **Slots [Kayed]:** each day has Morning, Afternoon, Evening, then Night (GDD §5).
2. **Day 1 = 1 September**, the morning after the prologue (DECISIONS 2026-12-02, Claude's call).
3. **Weeks are 7-day blocks from day 1**; week starts are days 1, 8, 15, 22, 29, 36, 43 …
   (DECISIONS 2026-12-02).
4. **Summer = May to September** (DECISIONS 2026-12-02). In summer, afternoons are too hot for outdoor
   work: rest or indoor work only (GDD §5, Kayed). In other months every slot is open.
5. **Chapter 1's full moon is 15 October (day 45)** (DECISIONS 2026-12-02; **Kayed confirmed 2026-12-03**:
   the M26 prologue's "moon in 10 days" is wrong and gets fixed). The deadline is the END of
   the moon night: waking on day 46 with the task undone is a game over (M07 design).
6. **Missed moon = game over [Kayed]**, then rewind to the weekly checkpoint (GDD §5). The rewind goes to
   the start of the current week — **Kayed confirmed 2026-12-03** ("rewind stays at the start of the current
   week"), replacing the GDD's "about a week before the moon" wording.
7. **Lost battles also rewind to the week's start** (DECISIONS 2026-12-02).
8. **Coming back up from the Well = long rest + the evening of the same day; sleeping = next morning.**
   This reconciles "dungeon trip = Morning + Afternoon" with "going back to town is a long rest".
   **Kayed confirmed the same-evening return (2026-12-02).** It supersedes the 2026-12-01 wording
   "long rest = going back to town … a day passes".
9. **Long rest** (Kayed, 2026-12-01): all HP and Grit full, short rests reset. **Short rest**: 3 per
   delve at a dungeon safe spot, +50% of max HP and Grit. Constants live in `PartyVitals`.
10. **Enemy respawn** (Kayed, 2026-12-02): beaten field enemies come back after a long rest
    (`PartyVitals.long_rest` → `WorldState.respawn_all`), including the same-evening return.
11. **Salvage piles refill each in-game week** (DECISIONS 2026-12-02, M09).
12. **Delves start in the morning only** (Kayed, DECISIONS 2026-12-03 "Daily rhythm"). **Built
    2026-12-03:** `CalendarRules.ALLOWED[&"dungeon"]` is morning only (table below).
13. **Saving only at safe spots** (Kayed, 2026-12-01). The weekly checkpoint (slot 0) is an automatic
    rewind point, separate from the player's safe-spot saves.

### Slots and activities (`CalendarRules`)

| Activity id | May start in | Slots used | Refusal text |
|---|---|---|---|
| `dungeon` | morning only (**built 2026-12-03**; was morning, afternoon) | 0 at entry; the trip ends at evening on return | "The Well is entered in the morning." (afternoon, evening, night) |
| `town_outdoor` | morning, afternoon, evening (not summer afternoon) | 1 | night: "It's night. Time to rest."; summer afternoon: "Too hot to work outside on a summer afternoon. Rest, or work indoors." |
| `town_indoor` | morning, afternoon, evening | 1 | night: "It's night. Time to rest." |
| `social` (majlis) | evening | 1 | "The majlis gathers in the evening." |
| `sleep` | any slot | to next morning | — |
| anything else | — | — | "You can't do that." |

- `Calendar.can_do(activity)` returns "" or the reason; while a missed moon is latched it returns
  "The moon has passed." for everything.
- `Calendar.spend(activity)` checks `can_do`, then advances one slot per cost.
- Night rolls into the next morning (`next_slot`). Nothing but sleep at night.

### Moving time: the one path

Every change of time goes through `Calendar._move_to(day, slot)` (ADR:
`docs/architecture/adr-0004-calendar-single-time-path.md`):
1. Refused (returns false) while a missed moon is latched.
2. A move to the same day and slot is a no-op that emits nothing.
3. The new day/slot is written to `GameState.data["calendar"]`. If the day changed, the **deadline is
   decided first**: a miss latches, emits `Calendar.moon_missed(chapter_id)`, routes to the game-over
   scene with `SceneRouter.force_to`, and sends no gameplay signal.
4. Otherwise `EventBus.day_advanced(day)` (if the day changed), then `EventBus.slot_changed(slot)`.
5. If a new day is a week start, the weekly checkpoint is written (if eligible).

Entry points: `advance_slot()`, `advance_day()` / `sleep()` (to next morning from any slot),
`return_from_dungeon()` (to evening of the same day, only if it is still morning or afternoon),
`skip_days(n, reason)` (one day at a time; stops at a miss), `debug_jump_to(day)` (calendar test).

### The Well in the real game
- Courtyard "Go down the Well" checks `Calendar.can_do(&"dungeon")`; refused in the afternoon, evening and night
  with "The Well is entered in the morning." (delves start in the morning only — built 2026-12-03). The calendar
  test's "Go down the Well?" button shows the same refusal.
- "Go back to town" at a safe spot and climbing out both call `PartyVitals.long_rest()` then
  `Calendar.return_from_dungeon()`.
- "Sleep until tomorrow" at the home safe spot in town: `PartyVitals.long_rest()` then `Calendar.sleep()`.

### Chapters and the moon deadline
- A chapter is a `ChapterDef` resource; `Chapters.PATHS` is the registry of valid ids; `Chapters.FIRST`
  = `chapter_1`. A save may only name a registered chapter (schema rejects others).
- The moon's task is a flag `moon_done_<chapter_id>` in `GameState` flags. `mark_moon_done()` sets it.
- Deadline missed when the task is not done and the day is past `moon_day`. Checked only on day changes.

### Missed-moon latch and game over
- On a miss, `_failed` latches: all time changes and activities are refused until a rewind or a load
  (`EventBus.state_loaded` clears it). `moon_missed` fires exactly once.
- The reason (`&"moon"` or `&"defeat"`, the latter set by the battle on a field defeat) is read once by
  the game-over scene (`take_game_over_reason`, consumed). An unknown or empty reason shows the defeat text.
- Game-over texts: moon — "The Well takes what it holds." / "The full moon rose and Barghash finished his
  step. Somewhere below, Maitha's song went quiet."; defeat — "The echoes close in..." / "The party falls
  in the dark under Al-Nadra."
- Buttons: "Wake at the start of the week" (shown only if a rewind point exists) and "Back to menu".

### Weekly checkpoint and rewind
- Written to slot 0 by `autosave()` when a new day is a week start, and by `ensure_rewind_point()` when a
  field scene (courtyard, dungeon) is entered and no usable checkpoint exists. `ensure_rewind_point` runs
  after the scene places Humaid and waits for any scene transition to finish.
- **Eligible to write** (`can_checkpoint`): moon not latched as missed, moon not overdue, no scene
  transition in flight. Otherwise `autosave()` returns `ERR_UNAVAILABLE`.
- **Offered for rewind** (`rewind_point`): `SaveService.peek(0)` (primary → staged → backup, exactly
  what a load would apply) is non-empty, from the CURRENT chapter, and not itself overdue.
- **Rewind** (`rewind(go_there := true)`): refuses with `ERR_BUSY` if the router is transitioning,
  `ERR_FILE_NOT_FOUND` if no valid rewind point, the save error if the load fails — all without touching
  live state. On success it clears the latch and reason and (if `go_there`) `SceneRouter.resume_saved()`
  goes to the scene and position stored in the checkpoint.
- Game-over UI: OK disables the button (never twice); ERR_BUSY "Not yet... try again in a moment.";
  ERR_FILE_NOT_FOUND "There is no start of the week to wake at." and hides the button; other errors show
  "The week's memory is lost: " + the save error.

### HUD (`CalendarHud`)
- CanvasLayer 40, panel top-right. Line 1: "<date> · <slot>" (e.g. "15 Oct · Evening"). Line 2:
  "Week N" plus " · Summer" in summer. Row: moon phase icon (44 px) + countdown text:
  "Full moon in N days" / "Full moon tomorrow" / "Full moon tonight!" / "The moon has passed" /
  "The moon's task is done". The countdown turns red when 3 or fewer days remain and the task is not done.
- The icon draws a lit part from the illumination; waxing is lit on the right, waning on the left.
- Refreshes on `slot_changed`, `day_advanced`, `state_loaded` and `flag_set`.
- Present in the courtyard (town), dungeon and the calendar test scene.

### Calendar test scene (dev)
A sandbox: real state and save folder are set aside on entry and restored on exit; its checkpoints go
to a throwaway folder; game-over routing is off and a missed moon shows an in-scene panel that rewinds
within the sandbox (`rewind(false)`).

### State and persistence
- Saved: `GameState.data["calendar"] = {day: int ≥ 1, slot: "morning"|"afternoon"|"evening"|"night",
  chapter: registered id}`; default `{1, "morning", "chapter_1"}`. Schema v6 added `chapter` (migration
  sets `"chapter_1"`). Flags `moon_done_<chapter>`. Salvage takes as `world.salvage[scene][node] = week`.
- Not saved: the missed-moon latch, the game-over reason, `route_game_over`.

---

## Formulas

All from `scripts/logic/calendar_rules.gd` unless noted.

Variables: `day` = absolute calendar day (int, ≥ 1; day 1 = 1 Sep); `slot` = one of the four slot ids;
`moon_day` = the chapter's full-moon day (`ChapterDef.moon_day`, chapter 1 = 45); `done` = the
`moon_done_<chapter>` flag; `SYNODIC` = 29.53 days; `age` in [0, SYNODIC); illumination in [0, 1].
Safe ranges for the knobs below are unspecified in code and docs.

| Formula | Expression | Purpose |
|---|---|---|
| Date of a day | `month = 9; dom = max(day, 1); while dom > MONTH_DAYS[month-1]: dom -= MONTH_DAYS[month-1]; month = month % 12 + 1` | Absolute day → (month, day of month). February always 28 days; no years. |
| Date label | `"%d %s" % [dom, MONTH_NAMES[month-1]]` | e.g. day 45 → "15 Oct" |
| Week of a day | `week_of(day) = (max(day, 1) - 1) / 7 + 1` (integer division) | Week number; salvage refill clock |
| Week start | `is_week_start(day) = day >= 1 and (day - 1) % 7 == 0` | Days 1, 8, 15 …: weekly checkpoint |
| Next slot | `i = index(slot); i == 3 ? (day + 1, morning) : (day, SLOTS[i + 1])` | Slot rollover |
| Summer | `month(day) in [5, 6, 7, 8, 9]` | Summer-afternoon rule |
| Days until moon | `moon_day - day` (`Calendar.days_until_moon`) | HUD countdown; negative after the moon |
| Lunar age | `age = fposmod(SYNODIC * 0.5 - (moon_day - day), SYNODIC)`, `SYNODIC = 29.53` | Days since the last new moon; exactly SYNODIC/2 (full) on `moon_day` |
| Illumination | `(1 - cos(TAU * age / SYNODIC)) * 0.5` | 0 = new … 1 = full; drives the HUD icon |
| Waxing | `age < SYNODIC * 0.5` | Which side is lit (same age as the illumination) |
| Deadline missed | `not done and day > moon_day` | Game over; the moon night itself is still in time |
| Salvage available | `taken == null or taken_week < week_of(day)` (`WorldState.salvage_available`) | A pile comes back once the week number increases |

Worked values (chapter 1, `moon_day = 45`):
- Day 1 = 1 Sep (week 1, summer); day 30 = 30 Sep (last summer day); day 31 = 1 Oct; day 45 = 15 Oct.
- Week 7 starts on day 43 (13 Oct): the last checkpoint before the moon. A miss on day 46 rewinds to day 43.
- New moon (illumination 0) at age 0 ≈ day 45 − 14.765 ≈ day 30.2; illumination(31) < 0.1.

---

## Edge Cases

**Handled in code**:
- **Moon night itself**: day 45 with the task undone is not a miss; only the move to day 46 is.
- **Task done in time**: no miss on any later day (`deadline_missed` false when done).
- **Repeated time after a miss**: latched; `sleep`/`advance_slot` return false, `can_do` refuses, and
  `moon_missed` fires once (`test_missed_moon_is_latched_and_fires_once`).
- **Listeners on the missed day**: no `day_advanced` or `slot_changed` is sent on the day of the miss.
- **Montage across a week boundary then into a miss**: `skip_days` steps one day at a time, so the
  checkpoint is the boundary day itself and survives the miss.
- **Overdue state**: never checkpointed; an overdue checkpoint is never offered.
- **Checkpoint from another chapter**: not offered (it is not this failure's week).
- **Primary save file broken, backup valid**: `SaveService.peek` follows the same candidates as the load,
  so a backup-only checkpoint is used.
- **Router busy when the player presses rewind**: `ERR_BUSY`, nothing changes; the UI asks to try again.
- **Missed moon while a battle hand-off or fade is pending**: `SceneRouter.force_to` cancels it and goes
  to game over (terminal transition).
- **No checkpoint at all**: the rewind button is hidden; "Back to menu" is focused.
- **Entering the dungeon mid-load**: the checkpoint is written after Humaid is placed and after the fade,
  so it records the restored position, not the entrance.
- **Returning from the Well in the evening or at night**: no change of slot (only morning/afternoon move
  to evening).
- **Same day and slot**: `_move_to` is a no-op, no signal.
- **Unknown chapter id in a save**: rejected by the schema; at runtime `chapter_id()` falls back to
  `chapter_1`.
- **Unknown game-over reason**: the defeat text is shown.
- **`date_of` with day < 1**: clamped to day 1.

**Not yet handled / unspecified in code**:
- What happens when chapter 1's moon task is done and the next chapter should start: no chapter
  transition exists (only one chapter is registered). Not yet built (M28+).
- `ensure_rewind_point` can write a mid-week checkpoint (first arrival of a new game, or when slot 0 is
  unusable). The "start of the week" may then not be a week start. Unspecified whether this is intended.
- Sleeping is allowed from any slot (including morning) and skips the rest of the day; `Calendar.sleep`
  does not call `can_do`. Unspecified whether sleeping in the morning should be allowed.
- Leap years and the year after April: not modelled (February = 28; months simply cycle).

---

## Dependencies

**Technical (this system uses)**:
- `GameState` (autoload): holds `data["calendar"]` and the `moon_done_<chapter>` flags.
- `EventBus` (autoload): `day_advanced`, `slot_changed`, `state_loaded`, `flag_set`.
- `SaveService` (autoload): `save`, `load`, `peek`, `AUTOSAVE_SLOT = 0`
  (`docs/architecture/adr-0003-save-schema-and-migrations.md`).
- `SceneRouter` (autoload): `is_transitioning`, `transition_finished`, `force_to`, `resume_saved`
  (`docs/architecture/adr-0001-scene-router-battle-handoff.md`).
- `StateSchema` / `SaveMigrations`: calendar validation and the v6 `chapter` migration.

**Dependents (systems that use this)**:
- Field encounters / battle: a field defeat sets the reason `&"defeat"` and goes to game over.
- `PartyVitals` rests and `WorldState.respawn_all` (enemy respawn) are called next to calendar moves
  by the safe-spot menu and `climb_out`.
- Salvage (`WorldState.salvage_available/take_salvage`, `SalvageNode` listens to `day_advanced`).
- Courtyard (the Well check), dungeon fields (checkpoint on arrival), game-over scene, HUD.
- Planned: town building slot cost (M10), majlis (M13), day loop and night summary (M14),
  Echo night drain (M15), surges (M19), chapter content (M26+).

**Design dependencies**: GDD §2.3 Withering surges (town clock), §6 dungeon, §7 crafting (salvage),
§8 core loop.

**Content dependencies**: `data/chapters/chapter_1.tres`; `scenes/main/game_over.tscn`.

---

## Tuning Knobs

| Parameter | Current value | Where | Notes |
|---|---|---|---|
| Start month | 9 (September) | `CalendarRules.START_MONTH` | Day 1 = 1 Sep |
| Month lengths | 31,28,31,30,31,30,31,31,30,31,30,31 | `CalendarRules.MONTH_DAYS` | No leap year |
| Summer months | 5,6,7,8,9 | `CalendarRules.SUMMER_MONTHS` | |
| Synodic month | 29.53 days | `CalendarRules.SYNODIC` | Moon icon only |
| Slot order | morning, afternoon, evening, night | `CalendarRules.SLOTS` | |
| Allowed slots per activity | see Detailed Rules table | `CalendarRules.ALLOWED` | |
| Slot cost | town_outdoor 1, town_indoor 1, social 1 | `CalendarRules.COST` | Others 0 |
| Week length | 7 (in formula) | `CalendarRules.week_of / is_week_start` | Hard-coded in the formula |
| Chapter 1 id / name | `chapter_1` / "The Ruin" | `data/chapters/chapter_1.tres` | |
| Chapter 1 start day | 1 | `chapter_1.tres` | Data only; not read by code |
| Chapter 1 moon day | 45 (15 Oct) | `chapter_1.tres` | The deadline |
| Chapter 1 surge days | [23] | `chapter_1.tres` | Data only until M19 |
| Chapter 1 free days | 18 | `chapter_1.tres` | Data only; GDD §7b ≈15–20 per chapter |
| `ChapterDef` defaults | start 1, moon 30, free 18 | `chapter_def.gd` | |
| Checkpoint slot | 0 | `SaveService.AUTOSAVE_SLOT` | |
| Short rests per delve | 3 | `PartyVitals.SHORT_RESTS_PER_DELVE` | |
| Short rest restore | 0.5 of max | `PartyVitals.SHORT_REST_FRACTION` | |
| HUD red threshold | ≤ 3 days, task not done | `calendar_hud.gd` | Literal in code |
| HUD moon icon size | 44 px | `CalendarHud.MOON_SIZE` | |
| HUD layer | 40 | `calendar_hud.gd` | |

**Balance concerns**:
- With 7-day blocks from day 1, the last checkpoint before chapter 1's moon is day 43, two days before
  the moon. A rewind gives only two days to finish the task. Kayed kept this on 2026-12-03 (rewind stays at
  the start of the current week).
- The red countdown threshold (3 days) is a literal in the HUD, not data.

---

## Acceptance Criteria

**Built (each cited test exists and passes in the gate)**:
- Day 1 is 1 September; slots roll over at night; weeks and summer computed correctly —
  `tests/logic/test_calendar_rules.gd` (`test_day_one_is_first_of_september`, `test_slots_roll_over_at_night`,
  `test_weeks`, `test_summer_is_may_to_september`).
- Summer afternoons block outdoor work only; slot rules and costs — `test_summer_afternoon_blocks_outdoor_work_only`,
  `test_slot_rules`, `test_slot_cost`.
- Moon illumination full on `moon_day`, near zero two weeks before; waxing then waning —
  `test_moon`, `tests/autoload/test_calendar.gd::test_moon_waxes_then_wanes`.
- Deadline: day 45 in time, day 46 missed, done-in-time safe — `test_deadline`, `test_moon_done_in_time_is_safe`.
- A new game starts day 1 morning, chapter 1 — `test_starts_day_one_morning_chapter_one`.
- Slots/days emit signals; one order (`day_advanced` then `slot_changed`) for sleep, montage and slot steps —
  `test_slots_and_days_emit_signals`, `test_one_signal_order_for_every_day_change`.
- `spend` uses a slot and respects rules — `test_spend_uses_a_slot_and_respects_rules`.
- Return from the Well ends at evening; sleep goes to next morning —
  `test_return_from_dungeon_ends_the_trip_at_evening`, `test_sleep_goes_to_next_morning`.
- Weekly autosave on week start, none mid-week — `test_weekly_autosave_on_week_start`, `test_no_autosave_mid_week`.
- Missing the moon → game over → rewind restores the week's state and scene —
  `test_missing_the_moon_triggers_game_over_and_rewind_restores_the_week`.
- Deadline decided before listeners; latch fires once; overdue never checkpointed —
  `test_deadline_is_decided_before_listeners_hear_the_new_day`, `test_missed_moon_is_latched_and_fires_once`,
  `test_overdue_state_is_never_checkpointed`.
- Montage: `test_skip_days_montage`, `test_skip_days_past_the_moon_stops_at_game_over`,
  `test_skip_that_misses_the_moon_keeps_the_last_week_boundary`.
- Checkpoint vetting: `test_wrong_chapter_or_overdue_checkpoint_is_not_offered`, `test_backup_only_checkpoint_is_used`.
- Rewind safety: `test_rewind_refuses_while_the_router_is_busy_and_changes_nothing`,
  `test_rewind_without_a_valid_checkpoint_changes_nothing`.
- Terminal transition over a pending hand-off: `test_missed_moon_supersedes_a_pending_handoff_with_game_over`.
- Saves: `test_v5_save_migrates_to_chapter_one`, `test_every_old_save_version_upgrades_to_v6`,
  `test_bad_calendar_values_are_rejected`, `test_unknown_chapter_is_rejected_by_the_schema`.
- Scenes (`tests/main/test_calendar_scenes.gd`): HUD reads and follows time, counts down, refreshes on task
  done; calendar test shows the summer rule and is a sandbox; game over offers rewind / hides it without a
  checkpoint; reason consumed on arrival; the Well refuses in the evening and opens in the morning; Humaid
  can focus the Well and go down.
- Dungeon checkpoint records the restored position — `tests/dungeon/test_test_room.gd::test_checkpoint_records_the_restored_position_not_the_entrance`.
- Salvage comes back next week, not before; refills when the week turns —
  `tests/dungeon/test_salvage.gd::test_salvage_comes_back_next_week_not_before`,
  `test_a_pile_refills_in_the_open_section_when_the_week_turns`.
- `bash tools/check.sh` green; M07 playtest and Codex review passed (`docs/PROGRESS.md`).

**Not yet built**:
- Surge deadlines on the calendar and withering (M19).
- Night: Echo drains, Obaid recovers (M15).
- Building and majlis spending slots in the real game (M10, M13); day loop + night summary (M14).
- The moon's task completed by play (M28) and a chapter transition; chapters 2–5 (M29+).
- Game-over Maitha scene replacing the text (M23+).
- Calendar HUD layout pass (M25).

---

## Open Questions and Follow-Up Work

### Questions Needing Kayed's Decision
1. ~~**Rewind distance**: GDD §5 says "rewind to about a week before the moon"; the code rewinds to the
   start of the current 7-day block, which for chapter 1 is day 43, two days before the moon.~~
   **Answered 2026-12-03 (Kayed): Option A — rewind stays at the start of the current week.** No code change.
2. ~~**Prologue → day 1**: M26 says the prologue "ends on Day 1 of the calendar with the moon in 10 days";
   chapter 1's moon is day 45 (44 days away on day 1).~~ **Answered 2026-12-03 (Kayed): the moon stays day 45;
   the M26 "10 days" text is wrong and gets fixed** (doc fix pending in M26).
4. ~~**Afternoon delves**: may a delve start in the afternoon?~~ **Decided 2026-12-03 (Kayed): no, morning
   only.** Code change pending.
3. **Mid-week first checkpoint**: should `ensure_rewind_point` only ever write on a week start?

### Flagged Follow-Up Work
- [ ] Make `dungeon` morning-only in `CalendarRules` (+ refusal text and a test) — Kayed 2026-12-03, pending.
- [ ] Move the HUD red threshold into data when the UI pass (M25) happens.
- [ ] Extend this doc when surges (M19), night effects (M15) and the next chapters land.

---

## Version History

| Date | Author | Changes |
|------|--------|---------|
| 2026-12-02 | Claude (reverse-doc) | Initial reverse-documentation from the M07 code, tests and docs |
| 2026-12-03 | Claude | Kayed's decisions: delves morning only (built 2026-12-03); moon stays day 45; rewind stays at week start |
