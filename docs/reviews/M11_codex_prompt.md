# Codex review: M11 · Falaj routing

Paste into Codex (game1 environment, branch claude/original-3d-action-rpg-v081uu). Send the answer to Claude.

```
You are reviewing milestone M11 of "The Echoes Beneath" (Godot 4.7.2, GDScript): the falaj. The Well
quarter now has a 2 m routing grid with a falaj head and the Well. At Hamdan's planning board the player
opens an overhead planner and DRAGS a path (mouse or stick/keys); each stroke becomes one falaj JOB that
lives in the town's shared construction system (plans / queue / works, keyed "falaj:<district>:<n>"),
with a site crate at its start cell, dug by Hamdan (role falaj_keeper) over work shifts like buildings
by Ustad Juma (each lead takes jobs of his own trade; a lead may help the other as one helper). Water
flows only through FINISHED pieces: a BFS from the head through connected openings; closed gates hold
water; buildings are wet when a wet channel touches their plot or a wet cistern is within 2 cells; each
head waters at most 6 destinations (nearest along the channel first; the Well takes a place). Strokes
can branch from finished or planned channel (that cell becomes a split; 4-way only as a cistern). Gates
toggle free; a finished stretch can be removed (half back); a gate/cistern on finished channel is a small
job. Save schema v12 adds town.falaj.
Read design/gdd/falaj-routing.md (approved) and docs/milestones/M11_falaj_routing.md (incl. "Claude's
defaults"), the 2026-12-03 DECISIONS rows, and design/gdd/town-district.md for the shared rules.

Review ONLY the M11 changes:
- data: scripts/data/district_def.gd (grid fields), scripts/data/channel_piece_def.gd, tools/make_town.gd,
  data/town/districts/fereej_al_bir.tres, data/town/channel_pieces/*.tres, data/town/workers/hamdan.tres
- logic: scripts/logic/falaj_grid.gd, scripts/logic/water_network.gd, scripts/logic/falaj_rules.gd,
  scripts/logic/town_rules.gd (jobs: cost/points/cap/role/name, helpers, validation),
  scripts/logic/construction_rules.gd (leads by trade, falaj finish), scripts/logic/town_data.gd,
  scripts/logic/save_migrations.gd (v12)
- scene/UI: scripts/town/falaj_view.gd, scripts/town/falaj_planner.gd, scripts/town/plot_view.gd (wet/dry),
  scripts/town/al_nadra.gd (board, Hamdan, crates, water on buildings, helper page for channels)
- input: tools/setup_input.gd + project.godot ("undo": Z / Backspace / X; "erase": right mouse / X / LB); tools/check.sh (planner shot)
- playtest: FalajRules.erase_planned/_normalize (erase planned cells: trim, split, unjoin, crate trim), planner erase drag
- tests: tests/logic/test_water_network.gd, tests/logic/test_falaj_rules.gd, tests/town/test_falaj_planner.gd,
  tests/logic/test_town_save.gd (version), existing town/construction tests

Look for, in priority order:
1. Solver correctness: openings both ways, gates, loops, disconnected pieces, cisterns (4-way + reach 2),
   the Well, multiple heads, head capacity ordering and ties, determinism, no mutation of input.
2. Planning rules: paths (diagonal jumps, doubling back, crossing), joins with finished vs planned vs
   digging channel, gates on non-straights, 4-way refusals, crates trimmed when costs change, undo of a
   branch, cancel/remove/stop refunds (half, floor of the sum), plot/Well/head cells, cost per 2 cells.
3. Shared construction: Hamdan vs Juma, leads helping the other trade (busy rules, deadlocks), queue
   order across trades, validation of falaj jobs (cells, up cells vs finished pieces, overlaps, crate vs
   cost, lead role), save v12 migration, rewind.
4. Planner UX/input: modality (pause, InputMode, menus on top), mouse ray to the grid, stick/keys repeat,
   drag release, camera restore, Esc, interaction with the bag/pause menus, readable texts.
5. Tests: important untested behaviour.

If Godot is available, run: godot --headless --path . --import && bash tools/check.sh.

Output: numbered findings with file:line, severity (high/medium/low), problem, concrete fix.
Say "no findings" for an empty category. Do not change files or open a pull request.
```
