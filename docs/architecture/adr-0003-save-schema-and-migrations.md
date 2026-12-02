# ADR-0003: Save Schema, Versioned Envelope and Stepwise Migrations

## Status

Accepted

> Reverse-documented on 2026-12-02 from a decision already built and in use since M04 (extended
> through M09). Recorded as Accepted because the decision is implemented, reviewed (M04–M09 Codex
> reviews) and governed by Kayed's standing rule in `CLAUDE.md`; Kayed may revise it.

## Date

2026-12-02 (decision originally made in M04, 2026-12-01; extended M06–M09)

## Last Verified

2026-12-02 — against `scripts/logic/save_migrations.gd` (`CURRENT = 10`),
`scripts/logic/state_schema.gd`, `scripts/autoload/save_service.gd` on Godot 4.7.2.

## Decision Makers

Kayed (creative director; save-point and data-loss decisions), Claude (lead developer; schema and
migration design), Codex reviews M04–M09 (findings that shaped the protocol).

## Summary

Every save is a JSON envelope `{schema_version, game_version, saved_at, state}` whose version is
the only version authority; loads recognise the version, migrate step by step to
`SaveMigrations.CURRENT`, then sanitise and validate before anything replaces live state. Saves are
treated as untrusted input, every new `GameState` key requires a version bump + migration +
validation + test, and a migration never silently drops player items (excess goes to storage).

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7.2 |
| **Domain** | Core |
| **Layer** | Foundation |
| **Knowledge Risk** | LOW for the APIs used (file, JSON, image, time APIs stable across 4.x); the engine version itself is HIGH-risk per `VERSION.md` |
| **References Consulted** | `docs/engine-reference/godot/VERSION.md`, `docs/engine-reference/godot/breaking-changes.md` (4.4: `FileAccess.store_*` return `bool`) |
| **Post-Cutoff APIs Used** | None after 4.4. Relies on the 4.4 change that `FileAccess.store_string()` returns `bool` (`_write_text` checks it). |
| **Verification Required** | Real Windows file locks (antivirus/OneDrive) during rename/remove — cannot be produced in the Linux cloud; manual check on Kayed's PC (M04 review #11) |

APIs actually used (verified in `save_service.gd`, `state_schema.gd`, `save_migrations.gd`):
`JSON.new()` + `JSON.parse()` / `.data` (quiet parse, no engine error on bad input),
`JSON.stringify(data, "\t", false, true)` (full precision), `FileAccess.open/WRITE`,
`store_string` (bool), `get_error`, `get_open_error`, `file_exists`, `get_file_as_string`,
`DirAccess.make_dir_recursive_absolute`, `rename_absolute`, `remove_absolute`, `dir_exists_absolute`,
`get_files_at`, `Image.duplicate/resize(INTERPOLATE_BILINEAR)/save_png/is_empty`,
`Time.get_datetime_string_from_system(true)`, `Time.get_ticks_usec()`, `ProjectSettings.get_setting`,
`error_string`, `is_finite`, `type_string`.

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | None |
| **Enables** | Every system that persists state (calendar, combat/vitals/progress, dungeon building, inventory/salvage); related ADR-0004 and ADR-0005 are being written in parallel |
| **Blocks** | None (already implemented) |
| **Ordering Note** | ADR-0001 (scene router hand-off) provides `SceneRouter.is_transitioning()` / `resume_saved()`, which load and rewind use; ADR-0002 (input & pause ownership) governs the save/load menus. Neither changes this decision. |

## Context

### Problem Statement
The game adds persistent state every milestone (world, vitals, progress, delve, chapter, built
structures, storage, salvage). Players' saves must keep loading across those changes, must never
half-load or crash on a bad file, and must never lose what the player earned.

### Current State
Before M04, M01 kept an inner `schema_version: 1` inside `GameState.data` and had no save files.
M01 review #7 required one version authority and validation before replacing live state.

### Constraints
- GDScript, JSON on disk (`user://saves`); JSON has one number type (ints come back as floats).
- Save files can be damaged, hand-edited or interrupted mid-write; they are untrusted.
- Mid-production: schema changes land every milestone; old saves from playtests must keep working.

### Requirements
- A version that can be recognised on every file, including the M01 bare format.
- Deterministic upgrade from any older version to the current one.
- All-or-nothing load; readable error/warning text for the menus.
- No silent loss of player items when a rule tightens.

## Decision

1. **Versioned envelope.** On disk: `{schema_version, game_version, saved_at, state}`. The version
   lives only on the envelope; `GameState.data` has no version key (v0→v1 removes the M01 inner one).
2. **Strict recognition** (`SaveMigrations.detect_version`): an envelope needs an object `state` and
   a non-negative integral `schema_version`; a bare dict is v0 only with the M01 marker (inner
   `schema_version == 1`) plus `calendar` and `flags` objects. Anything else is UNKNOWN and refused —
   never guessed to be legacy. Versions above `CURRENT` are refused as "from a newer version".
3. **Stepwise migrations to CURRENT.** `migrate()` deep-copies the input and applies one
   `_vN_to_vN+1` step per version until `CURRENT` (today 10). Steps add missing keys with defaults
   and never overwrite present data; unknown payload fields are preserved. Data fixes are their own
   version (v9: legacy M08 build ids → placements, rest spot refunded).
4. **Validation after migration.** Every decoded file goes parse → detect → migrate → sanitise
   (`from_json`: integral floats → ints; bounded depth 32; |int| ≤ 2^53 − 1; finite floats; text
   keys) → `StateSchema.validate`. Only a fully valid state replaces `GameState.data`, then
   `EventBus.state_loaded` fires. The same decode serves `load`, `peek` and `list_slots`.
5. **Saves are untrusted.** Validation checks types and ranges of every system key (calendar, party,
   player, world tables, items against the `Items` registry and stacks, salvage weeks not after the
   saved day, progress, vitals, delve). Systems that replay saved ids re-validate them (M08 review #1).
6. **Standing rule** (Kayed, `CLAUDE.md`): any new `GameState` key ⇒ bump `SaveMigrations.CURRENT`,
   add a migration step, extend `StateSchema.validate` (and `defaults()`), and add a test that
   migrates from the previous version and asserts the result validates.
7. **Data-loss policy.** A migration never silently drops a player's items. When v10 introduced
   stack caps, inventory counts above a stack were capped and the excess added to `storage` on top
   of existing stash counts (M09 review #4). Removed content is refunded (v9 rest spot → its
   materials). The only drop is item ids not in the registry (hand-edited saves; no build produced
   them).
8. **Crash-safe writes** (consequence of 4, M04 review #1): staged file → verify by re-reading →
   rotate a valid primary to `.bak` → promote → clean. Load falls back primary → newest staging →
   `.bak` and reports recovery.

### Architecture Diagram

```
save:  GameState.data ─sanitize─validate─► envelope{CURRENT} ─► slot_N.json.new.<usec>
                                                     verify ─► rotate(.bak) ─► slot_N.json

load:  [slot_N.json, newest .new.*, .bak] ─► JSON.parse ─► detect_version
         ─► (UNKNOWN|newer → refuse) ─► migrate vN→…→v10 ─► sanitize(from_json) ─► validate
         ─► GameState.data = state ─► EventBus.state_loaded
```

### Key Interfaces

- `SaveMigrations.CURRENT: int`, `UNKNOWN: int`, `detect_version(data) -> int`,
  `migrate(data: Dictionary) -> Dictionary` (`{}` if unknown/newer).
- `StateSchema.defaults() -> Dictionary`, `sanitize(v, from_json := false) -> {ok, value|reason}`,
  `validate(state) -> String` (`""` = valid).
- `SaveService.save(slot, thumbnail := null) -> Error`, `load(slot) -> Error`, `peek(slot) -> Dictionary`,
  `list_slots() -> Array[Dictionary]`, `delete(slot) -> Error`, `last_error()`, `last_warning()`.

### Implementation Guidelines

- Must store the schema version only on the envelope, never in `GameState.data`.
- Must add a new migration step (and bump `CURRENT`) for every new `GameState` key or changed
  meaning of saved data; must never edit an existing step's behaviour for already-shipped versions.
- Migration steps must only add or convert; they must not overwrite data the save already has.
- Must never replace `GameState.data` with anything that has not passed sanitise + validate.
- Must never treat an unrecognised file as a legacy save.
- Must never silently discard player items in a migration; route excess to `storage` or refund.
- Every migration must have a test from the previous version whose result passes `validate`.

## Alternatives Considered

### Alternative 1: Load whatever parses, fill gaps at use sites
- **Description**: no versions; systems default missing keys when they read them.
- **Pros**: no migration code.
- **Cons**: shape checks scattered everywhere; bad files crash later (M04 review #2 was exactly this).
- **Rejection Reason**: violates "validate before replacing live state" (M01 review #7).

### Alternative 2: Version inside the state
- **Description**: keep M01's inner `schema_version` in `GameState.data`.
- **Pros**: one less wrapper.
- **Cons**: two version authorities; the state can't be validated independently of its version.
- **Rejection Reason**: M01 review #7 / MASTER_PLAN §5.3 chose the envelope.

### Alternative 3: Godot binary/`Resource` saves (`store_var`, `.tres`)
- **Description**: serialise with engine formats.
- **Rejection Reason**: not recorded in the docs; unspecified. The plan fixed JSON from the start
  (MASTER_PLAN §5.3), which is human-readable (M04's test plan has Kayed break a file in Notepad).

## Consequences

### Positive
- Saves from every milestone (M01 bare format through v10) load in the current build.
- A bad, foreign or newer file is refused with a readable message; the game keeps running.
- One decode path means list, peek (rewind checkpoint vetting) and load always agree.

### Negative
- Every schema change costs a migration, validation code and a test (accepted as the standing rule).
- JSON loses the int/float distinction: integral floats reload as ints (a flag `2.0` → `2`).
- Validation calls into gameplay registries (`Items`, `Chapters`, `Party`, `Progress`,
  `PartyVitals`, `CalendarRules`), so the schema depends on them.

### Neutral
- Unknown extra state keys pass through unvalidated and are kept.

## Risks
- **A forgotten bump** when a key is added → old saves fail validation ("missing 'x'"). Mitigation:
  `validate` requires every default key, so tests that load an older fixture fail loudly.
- **Platform file locks** on Windows during rename → partial save. Mitigation: staging + `.bak`
  recovery; manual check pending (M04 review #11).
- **Tightened rules** (like v10 caps) could reject old data. Mitigation: the migration normalises
  first (cap + move excess), and its test asserts the result validates.

## GDD Requirements Addressed

| GDD System | Requirement | How This ADR Addresses It |
|------------|-------------|--------------------------|
| save.md | Everything the game remembers survives save → quit → load, with versioned files and a migration path | Envelope + stepwise migrations to `CURRENT` |
| save.md | A bad file never half-loads; the game keeps running | Validation after migration, before the swap; refusal codes + `last_error` |
| save.md | Saves are untrusted; unknown shapes are not legacy | Strict `detect_version`, sanitise + validate |
| save.md | New key ⇒ bump + migrate + validate + test | Implementation Guidelines / Decision 6 |
| save.md | Never silently lose player items (v10 excess to storage) | Decision 7 |
| calendar.md | Weekly checkpoint must be vetted exactly as a load would apply it | Single decode path shared by `peek` and `load` |
| inventory-salvage.md | Stack caps and salvage weeks persist and validate | v10 migration + validation rules |

## Performance Implications
- **CPU**: a save re-reads and decodes its own staging file (and the old primary) — negligible at
  current state sizes; not measured.
- **Memory**: deep copies of the state during sanitise/migrate.
- **Load Time**: up to three candidate decodes per slot in the worst case.
- **Network**: none.

## Migration Plan
Already in place. Future changes follow the standing rule: add `_vN_to_vN+1`, bump `CURRENT`,
extend `defaults()` and `validate()`, add a test from vN.

**Rollback plan**: a build cannot read saves newer than its `CURRENT` (refused as "newer"), so
rolling back a schema bump strands saves made in between; unspecified beyond that.

## Validation Criteria
- `tests/logic/test_save_migrations.gd` (envelope pass-through, v0 upgrade, newer refused, input not
  mutated, unknown shapes refused, unknown fields preserved).
- Per-version tests: `test_world_state.gd` (v1→), `test_party_vitals.gd` (v2→, v4→v5),
  `test_calendar.gd` (v5→v6, every old version → v6), `test_buildables.gd` (v6→v7),
  `test_m08_review.gd` (v8→v9), `test_inventory.gd` (v9→v10, result validates).
- `tests/autoload/test_save_service.gd` (round trip, refusals without half-loading, crash recovery).
- `bash tools/check.sh` green.

## Related
- `design/gdd/save.md` — the system this ADR serves.
- ADR-0001 scene router hand-off, ADR-0002 input & pause ownership; ADR-0004 / ADR-0005 (written in
  parallel).
- `docs/milestones/M04_save_load.md`, `docs/reviews/M04_codex_review.md` (#1, #2, #4–#7),
  `M08_codex_review.md` (#1, #8), `M09_codex_review.md` (#4, #5), `docs/MASTER_PLAN.md` §5.3.
- Code: `scripts/logic/save_migrations.gd`, `scripts/logic/state_schema.gd`,
  `scripts/autoload/save_service.gd`, `scripts/autoload/game_state.gd`.
