# M04 · Game state & save/load

**Phase:** Foundations · **Depends on:** M03 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
Everything the game remembers lives in `GameState` and survives save → quit → load, with versioned files and a migration path from day one.

## Carried over from the M01 Codex review (finding #7)
- **One version authority:** `schema_version` lives on the save **envelope** (MASTER_PLAN §5.3).
  M01 also put `schema_version` inside `GameState.data`; M04 must migrate/remove that inner key
  explicitly (and test it).
- **Validate before replacing live state:** load → migrate → validate/normalise the whole payload
  → only then swap into `GameState.data`. A bad file must never half-load.
- **Restrict persisted values to JSON shapes** (null, bool, int, float, String, Array, Dictionary):
  `GameState.set_flag` rejects Objects/Callables etc. (push_warning + ignore; was push_error in the first draft), and saves deep-copy
  so no aliased containers leak.

## Task checklist
- [x] `SaveService.save(slot: int) -> Error`, `load(slot: int) -> Error`, `list_slots() -> Array[Dictionary]`, `delete(slot: int)`
- [x] File format: `{schema_version, game_version, saved_at, state}` JSON at `user://saves/slot_N.json` + PNG thumbnail
- [x] Migrations: `scripts/logic/save_migrations.gd` with `static func migrate(data: Dictionary) -> Dictionary` stepping version→version
- [x] Corrupt/missing file handling: returns an error and never crashes; keeps a `.bak` of the previous save
- [x] Tests: round-trip equality, migration from a fake v0, corrupt-file error, missing-slot error
- [x] Debug save/load buttons in the pause menu (placeholder UI; later removed — saving happens only at save spots, DECISIONS 2026-12-01)
- [x] `tools/check.sh` green; screenshots checked
- [x] Codex review prompt written; review run; 11 findings verified & fixed (`docs/reviews/M04_codex_review.md`) (`docs/reviews/M04_codex_prompt.md`), review run, findings checked
- [x] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Build notes (2026-12-01)
- `StateSchema` (pure): defaults, JSON-safety check, normalise (integral floats → ints; JSON loses the
  int/float distinction), validate. `SaveMigrations` (pure): v0 = M01 bare dict with inner
  schema_version (detected by absence of "state"), v1 = envelope; refuses newer saves.
- `SaveService`: atomic write (as built later: staged write + verify + .bak, not .tmp → rename), previous save kept as .bak, all-or-nothing load
  (parse → migrate → normalise → validate → swap), quiet JSON parsing (JSON.parse_string prints an
  engine error on bad input), readable `last_error()`, slot listing, delete, best-effort thumbnail.
- `GameState.set_flag` returns bool; rejects non-JSON values; deep-copies. `schema_version` removed from
  the live state (envelope is the single authority).
- EventBus `before_save` / `state_loaded`; courtyard saves Humaid's position + facing and a crate flag.
- Pause menu (Esc/Start): Resume · Save slot 1 · Load slot 1 · Back. Replaces "Esc = back" from M03.
- Built by Opus directly (schema/migrations are design-heavy; the rest was small).

## Files touched
- `scripts/autoload/save_service.gd`
- `scripts/autoload/game_state.gd`
- `scripts/logic/save_migrations.gd`
- `tests/autoload/test_save_service.gd`
- `tests/logic/test_save_migrations.gd`
- `scenes/ui/pause_menu.tscn`

## Model / tool routing
| Who | Does |
|---|---|
| Opus | schema + migration design |
| Sonnet | implementation + tests |
| Codex (Kayed's PC) | milestone review |

## Acceptance criteria
- Round-trip tests pass for every `GameState` key
- A corrupt save shows an error message and the game keeps running
- `.bak` created on overwrite
- `check.sh` green

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. In the courtyard, interact with an object (sets a flag), then **Esc → Save slot 1**.
2. Quit the game, relaunch, **Esc → Load slot 1**. Is the flag remembered (the object shows 'already used')?
3. Optional: open `%APPDATA%/Godot/app_userdata/The Echoes Beneath/saves/`, break the file with Notepad, try loading. You should get an error message, not a crash.
