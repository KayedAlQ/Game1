# M04 Codex review: results & resolution (2026-12-01)

Reviewer: Codex (cloud), commit `8ed70a4`. 81 tests + smoke + flow passed; screenshots skipped.
Codex confirmed #2, #4 and #6 experimentally. Claude wrote 16 regression tests first (15 failed), then fixed.

| # | Finding (severity) | Verdict | Resolution |
|---|---|---|---|
| 1 | Failed write / backup rotation can leave the slot unrecoverable (high) | Valid | New commit protocol: write a uniquely named staging file (`slot_N.json.new.<usec>`), check `store_string` + file error, **re-read and verify** it, only then rotate (a *valid* primary → `.bak`; a damaged primary is discarded so it never replaces a good backup), promote, clean leftovers. Load tries primary → newest verified staging file → `.bak` and reports recovery via `last_warning()`. Fault-injection tests: failed write (nothing changes, no stray files), crash before rotation, crash after rotation (newer verified save recovered), corrupt primary + healthy backup (recovers), saving over a corrupt primary (good backup kept) |
| 2 | Malformed player payload loads "OK" then crashes (high) | **Valid, confirmed** | `StateSchema.validate` checks a non-empty `player`: scene text, exactly 3 finite numbers, finite yaw. Validation happens before the swap; `state_loaded` only for validated snapshots. Test asserts state unchanged and zero `state_loaded` |
| 3 | Delete ignores failures / can't clean leftovers (medium) | Valid | Removes every `slot_N.*` artifact (primary, .bak, staging, thumbnail), re-checks each, returns an error naming stuck files; works when only leftovers remain; test |
| 4 | Large integers silently lose precision (high) | **Valid, confirmed** | Ints must satisfy \|i\| ≤ 2^53−1, else refused by `set_flag` and by `save`; JSON written with full precision; tests for the boundary and π round trip |
| 5 | Bad keys crash normalise; unbounded recursion (medium) | Valid | One bounded `StateSchema.sanitize()` validates **and** copies (depth ≤ 32 → rejects cycles), refuses non-text keys, converts StringName keys/values, refuses NaN/INF; used by `set_flag`, save and load; tests |
| 6 | Missing `state` ⇒ treated as legacy; `{}` wiped progress (high) | **Valid, confirmed** | `SaveMigrations.detect_version`: v0 only with the M01 marker (inner schema_version 1) + calendar and flags objects; envelopes need an object `state` and a finite, non-negative, integral version; unknown → refused; unknown payload fields preserved; tests |
| 7 | List and load disagree (medium) | Valid | Both use the same non-mutating `_decode_file` (parse → recognise → migrate → sanitise → validate); statuses `ok` / `recovered` / `newer` / `invalid` / `damaged`; test with genuine v0, `{}`, newer, healthy |
| 8 | Freeing the open menu leaves the tree paused (medium) | Valid | `PauseMenu._exit_tree` releases the pause it owns; test frees the scene while paused |
| 9 | Interpolation reset before facing restored; camera not snapped (low) | Valid | Position + facing → reset interpolation → `CameraRig.snap_to_target()` |
| 10 | Thumbnail can show the pause menu / a stale picture (low) | Valid | Menu captures the gameplay frame **before** it's drawn and passes it to `save()`; PNG published via temp file; no image ⇒ old thumbnail removed |
| 11 | Missing failure-case tests (medium) | Valid | 16 new tests (97 total). **Not covered here:** a real Windows file lock (antivirus/OneDrive) can't be produced in the Linux cloud; the fault-injection hooks model the outcomes. Flagged for a manual check on Kayed's PC |
