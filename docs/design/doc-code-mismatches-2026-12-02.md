# Doc ↔ code mismatches found while writing the system GDDs (2026-12-02)

The five agents that reverse-documented combat, calendar, dungeon-building, inventory-salvage and save
listed every place where the older docs and the code disagree. They changed nothing. Kayed's decisions in
`DECISIONS.md` win; where a later decision replaced an earlier one, the code follows the later one.

## A. Need Kayed's call

| # | Question | Current behaviour |
|---|---|---|
| A1 | Should the "Sketch this room" prompt hide the room's name until it's sketched (like the "?????" build menu)? | The prompt shows the name, which is a small spoiler. |
| A2 | Is "one room of each kind per area" per *section* or per *layer*? | Per section (only Layer 1 section A exists). |
| A3 | Can built structures be removed or moved? | No. |
| A4 | Should ladders be allowed on rubble once it's braced? | No. |
| A5 | A rout (enemies flee) gives XP but no loot. Keep? | XP, no loot. |
| A6 | Contact counts as an ambush only from behind (more than 135° from Humaid's facing); the GDD says "get hit first → ambush". Keep? | Rear-only. |
| A7 | Field defeats offer an unlimited Retry that rolls the attempt back. Keep? | Unlimited. |
| A8 | Chapter 1's moon is day 45, but the M26 prologue text says "moon in 10 days". Which is right? | Day 45. |
| A9 | The weekly rewind goes to the start of the current 7-day week (for chapter 1 that's day 43, only 2 days before the moon). The GDD says "about a week before the moon". Keep? | Week start. |

## B. Small code issues (Claude to fix)

1. ~~`Storage.store_all()` also moves date cakes~~ — fixed 2026-12-02: cakes stay in the bag.
2. The town test scene's bag has no `can_open` check (only the dungeon sets one).
3. Comments are out of date: rest spots (replaced by safe rooms), "three kinds" in the build menu (now
   seven), "SafeRoomDoor" used for every room door, "Grit regenerates per turn" (it doesn't), the
   SceneRouter header about game over.
4. Field numbers live in code constants rather than data (the level gap 5/5, the 135° rear arc, short rests 3 /
   50%, the pit encounter, the chest contents, the coffee share), and two places define "3 short rests" and "3
   starter cakes". The plan is to move them to data when the balance pass (M41) needs them.

## C. Stale docs (Claude to update)

- `GDD.md` §1.1: "Grit/HP start full each battle" (later decision: they carry over); "3 fighters from a
  roster of 5" (the roster is 4 so far).
- `GDD.md` §5 and the DECISIONS 2026-12-01 rest lines: "a day passes" on going home (later decision: same evening).
- `GDD.md` §6 / DECISIONS M08: "rest spots you build" (replaced by safe rooms; the v9 migration refunds them).
- `GDD.md` §2.1b and DECISIONS both use "blueprints" for two different things (Al-Muhsin's town layout vs
  room blueprints).
- `M04_save_load.md`: the pause menu saves (it doesn't; saves only at safe spots), ".tmp → rename" writes
  (now staged + verified + .bak), and `push_error` (it's `push_warning`).
- `MASTER_PLAN.md` §5.3: envelope example still v1, "manual save in town".
- `M07_calendar.md`: lists a `calendar_hud.tscn` that doesn't exist (the HUD is built in code).
- `M09`: "icon placeholder" is actually `icon_color` (a palette index).

## D. Technical items (Claude, scheduled)

- **3D physics engine isn't pinned.** `physics/3d/physics_engine` reads `DEFAULT`. Godot 4.6+ uses Jolt for
  new projects and keeps the old setting for existing ones; the engine reference doesn't say which an
  unset key means here. Pinning it could change collision behaviour, so it stays as is (all tests pass) and
  gets measured and pinned in M42 (performance). `project.yaml`'s "Godot Physics 3D" is unverified until then.
- **Architecture review (CONCERNS).** Five more ADRs would close the gaps: data resources & registries,
  battle attempt commit/rollback, pure battle engine with seeded RNG, field-enemy perception/strikes,
  render budget with all rooms built. See `docs/architecture/architecture-review-2026-12-02.md`.
