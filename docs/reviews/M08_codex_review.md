# M08 Codex review: results & resolution (2026-12-02)

Reviewer: Codex (cloud), commit `991ef26` (all four playtest rounds). 312 tests + 9 smoke scenes +
flow passed; screenshots skipped (no Xvfb). Codex reproduced #1, #2, #4, #7. Claude verified every
finding against the code, fixed, and added regression tests (tests/dungeon/test_m08_review.gd).
312 → 325 tests.

| # | Finding (severity) | Verdict | Resolution |
|---|---|---|---|
| 1 | Malformed bridge id hangs loading; replay trusts bad ladders, overlaps, shared walls, duplicate rooms (high) | **Valid, reproduced** | Saved ids are untrusted: `canonical_placement` validates each against the layout, `apply_placements` also checks occupancy (no overlapping bridges, one door per wall, one room per kind, no duplicates) and returns only accepted canonical ids; all loops bounded; the section validates before building any geometry. Tests (garbage list; section with garbage still loads) |
| 2 | Esc leaves the Build menu open and the tree paused (medium) | **Valid, reproduced** | `BuildMode` processes while paused; Esc / [B] / pause close the menu and release PauseLock + InputMode; it never opens over another modal. Real-input test |
| 3 | Pocket-room fades have no shared hand-off ownership (medium) | Valid | `DungeonField` travel owner: room doors and ladders `begin_travel`/`end_travel`; a battle/scene hand-off supersedes it; while held: no pause, contacts are released, no fall guard; tweens killed on teardown and control restored only by the current owner. Test |
| 4 | One-cell bridge loses direction and height (medium) | **Valid, reproduced** | Bridges are stored by their FLOOR ends (`bridge@f>t`), so axis and height are explicit; old pit-end ids convert. Test (east–west gap at 3 m) |
| 5 | Ladders cross solid rails; climb tweens through them (medium) | Valid | A ladder replaces the rail on its edge (`opened_rails`; the kit skips it, a new ladder removes it). The climb runs under the travel lock. Test |
| 6 | Fall recovery can reuse an unsafe arrival point (medium) | Valid | Recovery poses must be safe (ground ray + capsule room); order: last safe ground → safe arrival → the section's authored spawn. Test (arrive over the chasm) |
| 7 | Confirm can charge for a placement no longer allowed (medium) | **Valid, reproduced** | `begin` refuses unavailable kinds; `confirm` rechecks blueprint, room limit, occupancy, current pose and hand-offs, prepares the structure before paying, checks payment, refunds if the layout refuses; cancel/exit clear the override and ghost. Tests |
| 8 | Early M08 saves lose paid fixed shortcuts and rest spot (medium) | Valid | Save v9: `l1a_bridge` → the chasm bridge placement, `l1a_ladder` → the canal ladder, `l1a_rest` → refunded (its wall can't be guessed); `l1a_brace` kept. Test |
| 9 | Party validation coerces before type checks (low) | Valid | Types and roster checked first. Test |
| 10 | Candidates rebuilt every physics tick (low) | Valid | Spot lists cached per kind, invalidated when placements change (no_build filtered at read). Render budget with all rooms built: to be measured on Kayed's GTX 980 (TOOLING perf HUD) |
| 11 | Tests bypass the input/hand-off they protect (medium) | Valid | Added: real Esc on the build menu, walking to a ladder's foot and climbing with the action button, save/load inside the safe room then leaving by the door, a pit victory returning into the pit then out through its door, malformed/legacy save fixtures. A navigation-enabled scene change isn't possible inside GUT; the router hand-off is exercised up to the field scene's take_return. |
