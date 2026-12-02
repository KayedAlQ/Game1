# Codex review: M08 · Dungeon kit & building shortcuts

Paste into Codex (game1 environment, branch claude/original-3d-action-rpg-v081uu). Send the answer to Claude.

```
You are reviewing milestone M08 of "The Echoes Beneath" (Godot 4.7.2, GDScript): a grey-box
section of the first dungeon layer, built from data on a 2 m grid by a code kit, where Humaid can
build permanent shortcuts (rope bridge, brace for rubble, ladder) and a rest spot that becomes the
section's safe spot. Read docs/milestones/M08_dungeon_kit.md (Design section) and the 2026-12-02
rows of docs/design/DECISIONS.md.

Review ONLY the M08 changes:
- logic: scripts/logic/dungeon_layout.gd, scripts/logic/inventory.gd, scripts/logic/build_rules.gd,
  scripts/logic/world_state.gd (built), scripts/logic/state_schema.gd + save_migrations.gd (save v7)
- kit & components: scripts/dungeon/dungeon_kit.gd, scripts/components/buildable.gd,
  scripts/dungeon/ladder_climb.gd, scripts/data/buildable_def.gd, data/buildables/*.tres,
  tools/make_buildables.gd
- scenes: scripts/dungeon/dungeon_field.gd (base extracted from the M06 test room: adopt_safe_spot,
  fall guard, climb_out), scripts/dungeon/test_room.gd, scripts/dungeon/layer1_section_a_layout.gd,
  scripts/dungeon/layer1_section_a.gd + scenes/dungeon/layer_1/section_a.tscn,
  scripts/autoload/scene_router.gd (FIELD_SCENES), scripts/main/courtyard_test.gd (Well target),
  scripts/main/boot.gd + scenes/main/boot.tscn, scripts/player/humaid_controller.gd (focus on removed
  interactables), tools/check.sh
- tests: tests/logic/test_dungeon_layout.gd, tests/logic/test_buildables.gd,
  tests/dungeon/test_layer1_section.gd, and the changed cases in tests/logic/test_world_state.gd

Look for, in priority order:
1. Soft-locks and traversal: can the player get stuck anywhere (cliff drops, the canal, the chasm,
   ladder ends, rubble, stair sides, camera in narrow streets)? Does the layout data match the built
   geometry (heights, ramp colliders, rails, rubble collider, bridge deck)? Fall guard edge cases
   (teleports, hand-offs, falling before landing). Ladder climbing during battles/menus/hand-offs.
2. Building: all-or-nothing payment, double builds (two presses, prompt removed mid-focus), persistence
   across save/load/long rest/revisits, sites already built on arrival, parts kept out of the tree
   (leaks / double frees), the rest spot becoming the safe spot (menus, save hooks, M06/M07 rules).
3. Saving: schema v7 migration from every older version, validation of inventory and world.built,
   scene keys (scene_file_path) for built ids, debug supplies flag.
4. Performance & rendering: piece counts / draw calls of the merged kit, lights, outline hulls,
   ghost materials (transparency, tweens), stairs.
5. Tests: important untested behaviour (e.g. the path checks vs the real physics).

If Godot is available, run: godot --headless --path . --import && bash tools/check.sh.

Output: numbered findings with file:line, severity (high/medium/low), problem, concrete fix.
Say "no findings" for an empty category. Do not change files or open a pull request.
```
