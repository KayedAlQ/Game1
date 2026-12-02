# Save & Load — Design Document

---
**Status**: Implemented (M04–M09) · Reverse-Documented
**Source**: `scripts/autoload/game_state.gd`, `scripts/autoload/save_service.gd`,
`scripts/logic/state_schema.gd`, `scripts/logic/save_migrations.gd`, `scripts/logic/world_state.gd`,
`scripts/logic/storage.gd`, `scripts/autoload/calendar.gd` (weekly checkpoint / rewind),
`scripts/ui/safe_spot_menu.gd`, `scripts/ui/pause_menu.gd`, `scripts/autoload/event_bus.gd`
**Docs consulted**: `docs/design/DECISIONS.md` (2026-12-01 save-point rows, vitals v3, progress v4,
M07 calendar, M08 building, M09 inventory / full bag), `docs/milestones/M04_save_load.md`,
`M06_field_encounters.md`, `M07_calendar.md`, `M08_dungeon_kit.md`, `M09_materials_inventory.md`,
`docs/reviews/M04–M09_codex_review.md`, `docs/MASTER_PLAN.md` §5.3
**Architecture**: `docs/architecture/adr-0003-save-schema-and-migrations.md`
**Date**: 2026-12-02
**Verified By**: pending review (Kayed)
**Implementation Status**: Implemented; the real save/load UI is not yet built (M25)
---

> **Reverse-Documentation Notice**
>
> This document was written **after** the implementation existed. It records what the code and
> Kayed's logged decisions say. Where intent is inferred rather than recorded it is marked
> `[inferred — confirm]`; where behaviour is not determined by the code it says "unspecified in code".

---

## Summary

Everything the game remembers lives in one dictionary, `GameState.data`. `SaveService` writes it to
versioned JSON files in numbered slots and reads it back through one strict pipeline:
parse → recognise version → migrate step by step → sanitise → validate → swap. A bad file never
half-loads. The player saves only at safe spots; a weekly checkpoint in slot 0 is the rewind point
after a game over.

---

## Overview

**Purpose**: Make progress survive quit/relaunch and give the calendar a "start of the week" to
rewind to, without ever corrupting or silently losing a player's progress.

**Scope**:
- Included: the shape of `GameState.data` and its defaults; JSON-safety and validation rules; slot
  files (save / peek / load / list / delete), crash-safe staged writes with a `.bak`, thumbnails;
  versioned envelope and migrations v0 → v10; `EventBus.before_save` / `state_loaded`; where saving
  is allowed (safe spots); the weekly checkpoint in slot 0 and the rewind that loads it.
- Excluded: what each system stores inside its key (owned by those systems' GDDs: calendar,
  combat/vitals, dungeon building, inventory/salvage); the game-over flow (calendar GDD); the real
  save/load menus (M25).

**Current Implementation**:
- `GameState` (autoload): `data: Dictionary`, `reset()` → `StateSchema.defaults()`, `get_flag`,
  `set_flag` (sanitised deep copy, refuses non-JSON values, emits `EventBus.flag_set`).
- `StateSchema` (pure): `defaults()`, `sanitize(v, from_json)`, `is_json_value`, `validate(state)`.
- `SaveMigrations` (pure): `CURRENT = 10`, `UNKNOWN = -1`, `detect_version`, `migrate`.
- `SaveService` (autoload): `save`, `peek`, `load`, `list_slots`, `delete`, `last_error`,
  `last_warning`, `slot_path`, `thumbnail_path`, `save_dir`, test hook `fault`.
- `Calendar.autosave / rewind_point / has_rewind_point / ensure_rewind_point / rewind`: slot 0.
- `SafeSpotMenu` saves to slot 1; `PauseMenu` loads slot 1 and has no Save.

**Design Intent** (from the logs):
- One version authority: the version lives on the envelope only (M01 review #7, M04).
- Validate before replacing live state; a bad file must never half-load (M04).
- Saving happens **only at safe spots** — water jars / built safe rooms in the dungeon, home in
  town; the pause menu can load but not save (DECISIONS 2026-12-01, Kayed; supersedes the earlier
  "pause-menu save as dev convenience").
- Saves are untrusted input (M04 review #2, #6; M08 review #1).
- Never silently lose player items when a rule tightens (M09 review #4: excess to the storeroom).
- Standing rule (CLAUDE.md): any new `GameState` key ⇒ bump `SaveMigrations.CURRENT`, add a
  migration + validation + test.

---

## Player Fantasy

`[inferred — confirm]` Saving is a small ritual of safety: you reach a water jar or your own safe
room, catch your breath, and lock in what you earned. Leaving the safety of a save point means the
descent carries real risk. A missed moon or a lost battle doesn't wipe you out — you "wake at the
start of the week" and try again with what you knew then. And the game is trustworthy: a crash, a
power cut or a game update never eats your save or the materials you hauled up from the Well.

---

## Detailed Rules

### 1. The state: `GameState.data`

`GameState.reset()` sets `data = StateSchema.defaults()`. Every system stores its persistent facts
under one top-level key. The version is **not** in `data` (it lives on the envelope).

| Key | Default | Holds | Added in schema |
|---|---|---|---|
| `calendar` | `{day: 1, slot: "morning", chapter: "chapter_1"}` | day ≥ 1, day slot, chapter id | v0/v1 (`day`, `slot`); `chapter` **v6** (M07) |
| `flags` | `{}` | story/world flags (any JSON value) | v0 |
| `party` | `[]` | active party (validated by `Party.problem`) | v0/v1 (added by v0→v1 if absent) |
| `inventory` | `{date_cake: 3}` | item id → count, capped at stack | v0/v1; caps + known-items rule **v10** (M09); starter cakes M09 (new games only) |
| `town` | `{}` | town state (no rules yet) | v0/v1 |
| `bonds` | `{}` | bonds (no rules yet) | v0/v1 |
| `player` | `{}` | `{scene, position[3], yaw}` or empty (no saved place) | **v1** (M04) |
| `world.defeated` | `{}` | scene path → [enemy ids] | **v2** (M06) |
| `vitals` | `{}` | character id → `{grit, hp}`; missing = full | **v3** (M06 playtest; `hp` from v5) |
| `progress` | `{level: 1, xp: 0}` | party level + XP | **v4** (M06 playtest) |
| `delve` | `{short_rests_left: 3}` | short rests left this trip | **v5** (M06 playtest) |
| `world.built` | `{}` | scene path → [build/placement ids] | **v7** (M08) |
| `storage` | `{}` | storeroom stash, item id → count | **v8** (M08 playtest 2) |
| `world.salvage` | `{}` | scene path → {node id → week taken} | **v10** (M09) |

v9 added no key: it rewrote legacy M08 build ids (see §5).

### 2. Persistable values (`StateSchema.sanitize`)

One bounded traversal both validates and deep-copies:
- Allowed: null, bool, int, float, String, Array, Dictionary with text keys. `StringName` keys and
  values become `String`.
- Refused: ints with |i| > 2^53 − 1; NaN/±INF; non-text dictionary keys; any other type (Object,
  Callable, Vector3…); nesting deeper than 32 (also catches cycles).
- With `from_json = true` (loads only), integral floats within the safe range become ints — so a
  float flag `2.0` comes back as int `2`.
- Used by `GameState.set_flag`, by `save()` (before writing) and by every load decode.

### 3. Validation (`StateSchema.validate`)

Runs on an already-sanitised copy; returns `""` or a readable reason. Checks, in order: state is an
object; every default key is present with the default's type; calendar day/slot/chapter; party;
player; `world.defeated` / `world.built` shapes; inventory and storage items and counts; inventory
stacks; `world.salvage` shape and weeks; progress; vitals; delve. Unknown extra keys are **not**
rejected (they are preserved by migration and kept by sanitise). Ranges are in **Formulas**.

### 4. Slots and files (`SaveService`)

- Folder `user://saves` (`save_dir`, overridable — the calendar sandbox and tests use their own).
- Per slot N: primary `slot_N.json`, backup `slot_N.json.bak`, staging files
  `slot_N.json.new.<usec>` (only after an interrupted save), thumbnail `slot_N.png` (+ `.png.tmp`
  while publishing).
- Slot use today: **0** = weekly checkpoint / rewind point (`SaveService.AUTOSAVE_SLOT`, M07);
  **1** = the single player slot (`SafeSpotMenu.SLOT`, `PauseMenu.DEBUG_SLOT`) "until the real save
  UI (M25)". Other slot numbers work in the API but no UI uses them.

**Envelope** (on disk, tab-indented JSON written at full float precision):
`{schema_version: CURRENT, game_version: ProjectSettings application/config/version, saved_at: UTC
"YYYY-MM-DDTHH:MM:SSZ", state: {...}}`.

**save(slot, thumbnail = null) → Error**
1. Clear `last_error`/`last_warning`; emit `EventBus.before_save` (scenes write runtime state such as
   Humaid's position/facing into `GameState.data["player"]`).
2. Sanitise + validate `GameState.data`; refuse with `ERR_INVALID_DATA` ("Can't save: …").
3. Make the folder; write a uniquely named staging file; on a failed/short write remove it and fail.
4. Re-read and fully decode the staging file; if it doesn't verify, remove it, `ERR_FILE_CORRUPT`
   ("nothing was changed").
5. Rotate: if a primary exists and decodes OK it becomes `.bak` (replacing the old `.bak`); a
   **damaged** primary is deleted instead, so it never replaces a good backup.
6. Promote staging → primary. Then delete leftover staging files for that slot.
7. Publish the thumbnail (resized to 320×180, via a temp file). With no image, any old thumbnail is
   removed so a stale picture is never shown.

**load(slot) → Error**: candidates in order primary → newest staging file → `.bak`. Each existing
candidate is decoded (parse → detect version → migrate → sanitise(from_json) → validate). The first
good one replaces `GameState.data`; if it was not the primary, `last_warning` says "Slot N was
damaged or incomplete; recovered from an unfinished save / the backup." Then
`EventBus.state_loaded` fires. If none is good, state is untouched, no signal fires, and the error
reflects the **first** problem: `ERR_FILE_NOT_FOUND` (no files), `ERR_FILE_UNRECOGNIZED` (newer
game), `ERR_INVALID_DATA` (invalid: reason), `ERR_FILE_CORRUPT` (damaged).

**peek(slot) → Dictionary**: exactly the state `load` would apply (same candidates, order and
checks) without touching `GameState`; `{}` if none is usable.

**list_slots() → Array[Dictionary]**: one entry per slot number that has any `slot_N.*` file,
sorted by slot: `{slot, status, saved_at, day, game_version, thumbnail}`; status is `ok` (primary
good), `recovered` (a later candidate good), or the primary's failure `newer` / `invalid` /
`damaged`. Uses the same decode as `load`, so list and load never disagree (M04 review #7).

**delete(slot) → Error**: removes every `slot_N.*` file; `ERR_FILE_NOT_FOUND` if there were none;
`ERR_FILE_CANT_WRITE` naming any file that could not be removed.

**last_error() / last_warning()**: player-readable text from the last operation; the menus show it.

### 5. Migrations (`SaveMigrations`)

Version recognition:
- **v0**: an M01 bare state dict with inner `schema_version == 1` **and** `calendar` and `flags`
  objects. Anything without that marker and without `state` is UNKNOWN (`{}` is refused — it used to
  load as v0 and wipe progress, M04 review #6).
- **v1+**: an envelope whose `state` is an object and whose `schema_version` is a non-negative
  integer (an integral, finite float is accepted). Above `CURRENT` = "newer", refused.

`migrate` deep-copies (never mutates input), wraps v0 in an envelope, then applies one step per
version until `CURRENT`, setting `schema_version` after each. Unknown payload fields are preserved.
Each step only adds what is missing:

| Step | Change |
|---|---|
| v0→v1 | remove the inner `schema_version`; add any missing of calendar, flags, party, inventory, town, bonds, player (defaults) |
| v1→v2 | add `world: {defeated: {}}` |
| v2→v3 | add `vitals: {}` |
| v3→v4 | add `progress: {level: 1, xp: 0}` |
| v4→v5 | add `delve: {short_rests_left: 3}` |
| v5→v6 | add `calendar.chapter = "chapter_1"` |
| v6→v7 | add `world.built: {}` |
| v7→v8 | add `storage: {}` |
| v8→v9 | in `world.built["res://scenes/dungeon/layer_1/section_a.tscn"]`: `l1a_bridge` → `bridge@0,-7>0,-3`, `l1a_ladder` → `ladder@5,-3>4,-3` (deduplicated); `l1a_rest` removed and refunded `coral_stone +2, old_timber +1` into the inventory; other ids kept |
| v9→v10 | add `world.salvage: {}`; inventory and storage keep only known item ids with count ≥ 1; inventory counts above the item's stack are capped and the **excess is added to storage** on top of existing stash counts |

After migration the result is sanitised and validated like any save; migrations do not need to
produce perfect data, validation is the gate.

### 6. Where saving happens

- **Player saves**: only from `SafeSpotMenu` → Save (slot 1), which captures the gameplay frame
  *before* the menu draws (skipped in headless) and passes it as the thumbnail. Safe spots: dungeon
  water jars, built safe rooms (camp), and the home spot in town. Before a dungeon section has a
  built rest spot / safe room, it has no save point (DECISIONS 2026-12-02, M08).
- **Pause menu**: Resume · Load (slot 1) · Back to menu. Load is refused while `SceneRouter` is
  transitioning ("Can't load right now."). On success with no warning the menu closes; with a
  recovery warning it stays open and shows the warning; on failure it shows `last_error()`.
- **After any load**, field scenes listening to `state_loaded` call `SceneRouter.resume_saved()`,
  which goes to the saved field scene and position, or to town if the save has no usable place
  (M06 review #5).

### 7. Weekly checkpoint (slot 0) and rewind

- `Calendar.autosave()` saves slot 0 (no thumbnail) only if `can_checkpoint()` is empty: moon not
  missed, moon not overdue, no scene transition in flight.
- Written when time crosses into a new week (day 1, 8, 15 …) — montage skips go a day at a time so
  the checkpoint lands on the boundary — and by `ensure_rewind_point()`, which scenes call after
  placing Humaid (waiting for any fade) and which autosaves whenever no usable rewind point exists.
- `rewind_point()` = `peek(0)`, accepted only if it is from the **current chapter** and its own date
  is not already past the moon deadline.
- `rewind()` refuses with `ERR_BUSY` (router transitioning) or `ERR_FILE_NOT_FOUND` (no usable
  point) **before** touching state; otherwise loads slot 0, clears the missed-moon latch and asks the
  router to go to the saved place. The game-over scene's "Wake at the start of the week" uses it.

### 8. Events

- `EventBus.before_save` — emitted at the start of every `save()`; listeners write runtime state.
- `EventBus.state_loaded` — emitted only after a validated state has replaced `GameState.data`.
  Listeners today: calendar HUD refresh, calendar (clears the missed-moon latch), salvage nodes
  refresh, dungeon field / courtyard re-route via `resume_saved`.

### Not yet built (M25)
- Real title / pause / save-load menus with multiple slots, slot list with thumbnails, delete.
  `list_slots()`, `delete()` and thumbnails exist in the API but no player-facing UI uses them.
  (M25 checklist: "Menus: title, pause, save/load, settings".)

---

## Formulas

**Slot layout** (`d` = `save_dir`, default `user://saves`):
- primary `d/slot_N.json`; backup `slot_N.json.bak`; staging `slot_N.json.new.<Time.get_ticks_usec()>`;
  thumbnail `slot_N.png`. "Newest staging" = lexical descending sort of the file names.
- slot of a file = integer before the first `.` after `slot_`.

**Version stepping**:
- `v_out = CURRENT = 10`; steps applied = `CURRENT − v_in` (v0 = 10 steps); `v_in > CURRENT` → refuse;
  `v_in = UNKNOWN (−1)` → refuse.

**Validation ranges** (`StateSchema.validate`):

| Field | Rule |
|---|---|
| any int | \|i\| ≤ 2^53 − 1 = 9007199254740991 |
| any float | finite |
| nesting depth | ≤ 32 |
| `calendar.day` | int ≥ 1 |
| `calendar.slot` | one of morning, afternoon, evening, night |
| `calendar.chapter` | a registered `Chapters` id |
| `player` | empty, or `scene` text + `position` of exactly 3 finite numbers + finite `yaw` |
| `world.defeated` / `world.built` | object of scene → list of text ids |
| `inventory`, `storage` | known item ids; counts int ≥ 1 |
| `inventory[id]` | ≤ `Items.stack_max(id)` (99 materials by default, 9 date cakes) |
| `storage[id]` | no upper bound |
| `world.salvage[scene][node]` | int, 1 ≤ week ≤ `week_of(calendar.day)` |
| `progress.level` | int 1 … `Progress.MAX_LEVEL` (99) |
| `progress.xp` | int ≥ 0 |
| `vitals[id].hp`, `.grit` | if present, int ≥ 0 |
| `delve.short_rests_left` | int 0 … `PartyVitals.SHORT_RESTS_PER_DELVE` (3) |

`week_of(day) = (max(day, 1) − 1) div 7 + 1`; week start ⇔ `day ≥ 1 and (day − 1) mod 7 == 0`.

**v10 cap** (per known item id, inventory count `n`, stack `s`):
`inventory[id] = min(n, s)`; `storage[id] += max(0, n − s)`. Ids with resulting count < 1 are dropped.
Example (the v10 test): rope n = 150, s = 99, stored 5 → inventory 99, storage 5 + 51 = 56.

**Salvage validity example**: day 8 → `week_of(8) = (8 − 1) div 7 + 1 = 2`; a pile recorded as week 3
is invalid, week 1 or 2 is valid.

**v9 refund**: per `l1a_rest` id found: `inventory.coral_stone += 2`, `inventory.old_timber += 1`.

**Thumbnail**: resized to 320 × 180, bilinear.

None beyond these.

---

## Edge Cases

**Handled in code**:
- Missing slot → `ERR_FILE_NOT_FOUND`, state unchanged.
- Corrupt JSON / unknown shape / `{}` → refused as damaged, never treated as legacy.
- Save from a newer game → refused (`ERR_FILE_UNRECOGNIZED`), message "from a newer version".
- Malformed `player` (wrong length, NaN) → refused before the swap; no `state_loaded`.
- Failed or short write → staging file removed, old save untouched, no stray files (`fault =
  fail_write`).
- Crash before rotation → old primary still loads (`crash_before_rotate`).
- Crash after rotation, before promotion → newest verified staging file is recovered on load, with a
  warning (`crash_after_rotate`).
- Corrupt primary + healthy `.bak` → recovers from the backup with a warning; saving over a corrupt
  primary keeps the good backup.
- Delete with only leftover files (no primary) → still cleans them.
- Saving state that holds a non-JSON value or a too-large int → refused, nothing written.
- `set_flag` with an Object/Callable/NaN → refused with a warning, returns false.
- Checkpoint from another chapter, or one whose date is past the moon → not offered; rewind refuses
  without touching state. Backup-only checkpoint → used (peek follows load's candidates).
- Rewind / pause-menu load while the router is mid-transition → refused.
- Overdue or missed-moon state → never written as a checkpoint.
- Old M08 build ids → converted or refunded (v9). Pre-M09 inventories above a stack → excess to
  storage (v10). Salvage week later than the saved day → invalid.
- Headless run → no viewport snapshot; the safe-spot save has no thumbnail.

**Behaviour worth knowing**:
- A float flag `2.0` reloads as int `2` (JSON has one number type).
- Weekly checkpoints carry no thumbnail, so saving slot 0 removes any thumbnail there.
- Unknown extra state keys survive load and save untouched (not validated, not removed).
- v10 silently drops item ids that are not registered items (code comment: nothing in M08 made
  them; only a hand-edited save could). This is the one place items are dropped.
- `save()` aborted by a fault hook returns `ERR_BUSY` without setting `last_error` (test-only path).
- `delete()` on an empty slot returns `ERR_FILE_NOT_FOUND` without setting `last_error`.

**Not handled / unclear**:
- A real Windows file lock (antivirus/OneDrive) cannot be reproduced in the Linux cloud; the fault
  hooks model the outcomes. Flagged in M04 review #11 for a manual check on Kayed's PC.
- `SaveService.save()` itself does not refuse during a scene transition; only `Calendar.autosave()`
  checks. Player saves come from a modal menu that pauses the tree, so this is unspecified in code
  rather than handled.
- Storage has no upper limit; whether it should is not decided.
- No limit on how many slots `list_slots()` reports or on slot numbers; unspecified in code.

---

## Dependencies

**Technical**:
- `EventBus` (`before_save`, `state_loaded`, `flag_set`), `ProjectSettings` (game version).
- Validation calls into: `CalendarRules` (slots, `week_of`), `Chapters` (known ids), `Party.problem`,
  `Items` (exists, stack_max — data in `data/items/*.tres`), `Progress.MAX_LEVEL`,
  `PartyVitals.SHORT_RESTS_PER_DELVE`.
- `SceneRouter` (`is_transitioning`, `resume_saved`) for safe loading and returning to the saved place.
- `PauseLock` / `InputMode` for the menus.

**Design dependencies** (systems that store state here):
- Calendar & time (`design/gdd/calendar.md`): `calendar`, the weekly checkpoint, rewind, game over.
- Combat, encounters & party (`design/gdd/combat.md`): `party`, `vitals`, `progress`, `delve`,
  `world.defeated`.
- Dungeon exploration & building (`design/gdd/dungeon-building.md`): `world.built`, safe rooms as
  save points, `storage`.
- Materials, inventory & salvage (`design/gdd/inventory-salvage.md`): `inventory`, `storage`,
  `world.salvage`.
- Scene flow (`docs/architecture/adr-0001-scene-router-battle-handoff.md`) and input/pause ownership
  (`adr-0002-input-and-pause-ownership.md`).

**Content**: none (no assets); item definitions in `data/items/` are read for validation.

---

## Tuning Knobs

| Parameter | Current Value | Where | Rationale |
|---|---|---|---|
| `SaveMigrations.CURRENT` | 10 | `save_migrations.gd` | bumped with every new key (standing rule) |
| `SaveService.DEFAULT_DIR` | `user://saves` | `save_service.gd` | MASTER_PLAN §5.3 |
| `SaveService.AUTOSAVE_SLOT` | 0 | `save_service.gd` | weekly checkpoint / rewind (M07) |
| `SafeSpotMenu.SLOT` / `PauseMenu.DEBUG_SLOT` | 1 | UI scripts | one slot until M25 |
| `SaveService.THUMB_SIZE` | 320 × 180 | `save_service.gd` | slot-list preview |
| `StateSchema.MAX_DEPTH` | 32 | `state_schema.gd` | rejects cycles / absurd nesting |
| `StateSchema.MAX_SAFE_INT` | 2^53 − 1 | `state_schema.gd` | not tunable: JSON double precision |
| New-game inventory | `{date_cake: 3}` | `StateSchema.defaults()` | DECISIONS 2026-12-02 (M09) |
| New-game short rests | 3 | `StateSchema.defaults()`, v4→v5 | matches `PartyVitals.SHORT_RESTS_PER_DELVE` but is a literal, not a reference |
| v9 rest-spot refund | coral_stone 2, old_timber 1 | `L1A_REST_REFUND` | the M08 rest-spot cost (DECISIONS 2026-12-02) |

**Concerns**: the default short-rest count and starter cakes are literals in the schema rather than
read from data (coding standard: gameplay values data-driven). Not a bug today.

---

## Acceptance Criteria

Each is covered by an existing GUT test (run by `bash tools/check.sh`).

**Round trip and format**
- [x] Save then load restores the exact state, ints stay ints — `tests/autoload/test_save_service.gd::test_round_trip_restores_exact_state_including_ints`
- [x] File on disk is `{schema_version, game_version, saved_at, state}` — `::test_envelope_shape_on_disk`
- [x] Overwrite keeps a `.bak` and leaves no temp files — `::test_overwrite_keeps_bak_and_leaves_no_tmp`
- [x] Full-precision doubles, StringName keys and Unicode round-trip — `::test_fractional_doubles_round_trip_at_full_precision`, `::test_stringname_keys_and_unicode_round_trip`
- [x] `before_save` fires on save, `state_loaded` on a good load only — `::test_signals_around_save_and_load`
- [x] Player position, facing and a flag survive save/load in the courtyard — `tests/main/test_courtyard_save.gd::test_position_and_crate_flag_round_trip`

**Refusals never half-load**
- [x] Missing slot / corrupt file / invalid state / newer save refused with state unchanged — `::test_missing_slot_is_not_found_and_state_unchanged`, `::test_corrupt_file_is_refused_and_state_unchanged`, `::test_invalid_state_is_refused_without_half_loading`, `::test_newer_save_is_refused`
- [x] `{}` is not a legacy save — `::test_empty_object_is_refused_not_loaded_as_legacy`, `tests/logic/test_save_migrations.gd::test_unknown_shapes_are_refused`
- [x] Malformed player refused before the swap — `::test_malformed_player_is_refused_before_swap`
- [x] Large ints, NaN, cycles and bad keys refused without a crash — `::test_large_integers_are_refused_not_silently_rounded`, `::test_non_finite_recursive_and_bad_keys_are_rejected_without_crashing`

**Crash safety**
- [x] Failed write changes nothing — `::test_failed_write_changes_nothing`
- [x] Interrupted before / after rotation recovers correctly — `::test_interrupted_before_rotation_keeps_old_save`, `::test_interrupted_after_rotation_recovers_the_new_save`
- [x] Corrupt primary recovers from a healthy backup; saving over it keeps the backup — `::test_corrupt_primary_with_healthy_backup_recovers`, `::test_saving_over_a_corrupt_primary_keeps_the_good_backup`
- [x] List agrees with load; list and delete work; delete cleans leftovers — `::test_list_slots_agrees_with_load`, `::test_list_and_delete_slots`, `::test_delete_cleans_leftovers_even_without_primary`

**Migrations (every version reaches CURRENT and validates)**
- [x] Current envelope passes through; input never mutated; unknown fields kept — `tests/logic/test_save_migrations.gd::test_current_envelope_passes_through`, `::test_migrate_does_not_mutate_input`, `::test_unknown_payload_fields_are_preserved`
- [x] v0 (M01) upgrades — `test_save_migrations.gd::test_v0_m01_shape_is_upgraded`, `test_save_service.gd::test_v0_file_loads_through_migration`
- [x] v1→v2 world — `tests/logic/test_world_state.gd::test_v1_envelope_migrates_to_current_with_world`
- [x] v2→v3 vitals; v4 carried Grit → v5 — `tests/logic/test_party_vitals.gd::test_v2_save_migrates_with_empty_vitals`, `::test_v4_save_with_carried_grit_loads_into_v5_and_the_next_battle`
- [x] v5→v6 chapter; every old version → v6 — `tests/autoload/test_calendar.gd::test_v5_save_migrates_to_chapter_one`, `::test_every_old_save_version_upgrades_to_v6`
- [x] v6→v7 built — `tests/logic/test_buildables.gd::test_v6_save_migrates_to_v7`
- [x] v8→v9 legacy build ids — `tests/dungeon/test_m08_review.gd::test_v8_legacy_build_ids_become_placements_or_refunds`
- [x] v9→v10 salvage + caps, excess to storage, result validates — `tests/logic/test_inventory.gd::test_v9_save_migrates_to_v10`

**Validation of system keys**
- [x] Bad parties, vitals, out-of-range progress/rests, unknown chapter, bad inventories, future salvage week rejected — `tests/logic/test_party.gd::test_schema_rejects_bad_parties`, `test_party_vitals.gd::test_bad_vitals_are_rejected`, `::test_out_of_range_values_are_rejected_not_silently_clamped`, `test_calendar.gd::test_unknown_chapter_is_rejected_by_the_schema`, `test_inventory.gd::test_schema_rejects_bad_inventories`, `::test_schema_rejects_a_salvage_week_in_the_future`
- [x] System state survives save/load — `test_world_state.gd::test_defeated_survives_save_and_load`, `test_party_vitals.gd::test_vitals_survive_save_and_load`, `test_buildables.gd::test_built_is_permanent_and_survives_save_load_and_long_rest`, `tests/dungeon/test_salvage.gd::test_a_loaded_save_puts_piles_back_as_saved`, `tests/dungeon/test_layer1_section.gd::test_storeroom_stashes_and_returns_materials_and_saves`, `tests/dungeon/test_m08_review.gd::test_save_inside_the_safe_room_load_and_walk_out`, `::test_section_with_garbage_placements_still_loads`

**Checkpoint and rewind**
- [x] Autosave on week start, not mid-week; never when overdue — `test_calendar.gd::test_weekly_autosave_on_week_start`, `::test_no_autosave_mid_week`, `::test_overdue_state_is_never_checkpointed`
- [x] Wrong-chapter/overdue checkpoint not offered; backup-only checkpoint used — `::test_wrong_chapter_or_overdue_checkpoint_is_not_offered`, `::test_backup_only_checkpoint_is_used`
- [x] Rewind restores the week; refuses when busy or without a checkpoint, changing nothing — `::test_missing_the_moon_triggers_game_over_and_rewind_restores_the_week`, `::test_rewind_refuses_while_the_router_is_busy_and_changes_nothing`, `::test_rewind_without_a_valid_checkpoint_changes_nothing`
- [x] Game-over scene offers/hides rewind; load made elsewhere places Humaid — `tests/main/test_calendar_scenes.gd::test_game_over_for_the_moon_offers_rewind_to_the_week`, `::test_game_over_without_a_rewind_point_hides_the_button`, `::test_courtyard_places_humaid_from_a_load_made_elsewhere`

**Standing rule (process, per change)**
- [ ] Any new `GameState` key: `CURRENT` bumped, a `_vN_to_vN+1` step added, `validate` extended, and
  a migration test from the previous version asserting the result validates.

**Not yet built**
- [ ] Multi-slot save/load menus with thumbnails and delete — **Not yet built (M25)**.
- [ ] Manual check of save behaviour under a real Windows file lock — not automatable (M04 review #11).

---

## Open Questions and Follow-Up Work

1. **Storage cap**: storage counts have no upper bound; decide whether the stash is unlimited.
2. **Unknown item ids in v10**: dropped silently (hand-edited saves only). Confirm that is acceptable
   under the "never silently drop player items" policy.
3. **Player Fantasy** above is inferred — Kayed to confirm.

## Version History

| Date | Author | Changes |
|---|---|---|
| 2026-12-02 | Claude (reverse-doc) | Initial reverse-documentation from the M04–M09 save code, tests and logs |
