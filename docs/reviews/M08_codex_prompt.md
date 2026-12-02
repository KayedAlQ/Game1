# Codex review: M08 · Dungeon kit & building shortcuts

Paste into Codex (game1 environment, branch claude/original-3d-action-rpg-v081uu). Send the answer to Claude.

```
You are reviewing milestone M08 of "The Echoes Beneath" (Godot 4.7.2, GDScript): a grey-box
section of the first dungeon layer, built from data on a 2 m grid by a code kit, where Humaid can
build permanent shortcuts. After Kayed's playtest, building is FREE: a build mode snaps ladders,
rope bridges and one safe-room door to any valid spot; the door leads to a separate safe room (rest,
save, home, party swap). The section also has fun rooms (coffee house, a lost potter, a crawler nest,
a loft only a built ladder reaches), and the party can be changed (Humaid + 2 of Mahra/Kayed/George).
Then (playtest 2) rooms became buildable too: sketching a hand-made room teaches its blueprint; a monster
pit, shelter, coffee house or storeroom can then be built through any wall (one of each per area).
Playtest 3 fixed an unreachable prompt (ignore_bodies) and added exit doors and placeholder signage.
Read the "Playtest 1/2/3 changes" sections of the milestone file too. Read docs/milestones/M08_dungeon_kit.md (Design section) and the 2026-12-02
rows of docs/design/DECISIONS.md.

Review ONLY the M08 changes:
- logic: scripts/logic/dungeon_layout.gd, scripts/logic/inventory.gd, scripts/logic/build_rules.gd,
  scripts/logic/world_state.gd (built), scripts/logic/state_schema.gd + save_migrations.gd (save v7)
- free building: scripts/dungeon/build_mode.gd, scripts/dungeon/dungeon_structures.gd,
  scripts/dungeon/pocket_room.gd, scripts/dungeon/rooms.gd, scripts/dungeon/pit_room.gd,
  scripts/dungeon/shelter_room.gd, scripts/dungeon/maqha_room.gd, scripts/dungeon/store_room.gd,
  scripts/logic/blueprints.gd, scripts/logic/people.gd, scripts/logic/storage.gd (save v8),
  data/buildables/*_room.tres, scripts/dungeon/safe_room.gd, scripts/ui/party_menu.gd, scripts/logic/party.gd (+ battle_controller
  party selection, party_vitals.party, state_schema party validation), tools/setup_input.gd ("build"),
  scripts/autoload/input_hints.gd, tools/make_battle_data.gd (George, Tide Lash), data/characters/george.tres,
  data/abilities/tide_lash.tres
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
  tests/dungeon/test_layer1_section.gd, tests/dungeon/test_dungeon_stairs.gd,
  tests/dungeon/test_every_prompt_reachable.gd (+ scripts/components/interactable.gd ignore_bodies,
  humaid_controller._can_see), tests/logic/test_party.gd,
  and the changed cases in tests/logic/test_world_state.gd

Look for, in priority order:
1. Free building: invalid or overlapping placements (two ladders/bridges on one spot, bridges into
   rock, a door into a nest, ladders onto rails/stairs), placement ids parsing untrusted save text,
   build mode vs menus/battles/hand-offs/pause (input routing, action_override left set), the safe
   room and the other built rooms (enter/leave during fades or battles, saving/loading inside them,
   return points, a pit fight's return into the pit, daily flags, people states and the shelter,
   storeroom moves, one-door-per-wall and one-room-per-kind rules, blueprint flags).
2. Soft-locks and traversal: can the player get stuck anywhere (cliff drops, the canal, the chasm,
   ladder ends, rubble, stair sides, camera in narrow streets)? Does the layout data match the built
   geometry (heights, ramp colliders, rails, rubble collider, bridge deck)? Fall guard edge cases
   (teleports, hand-offs, falling before landing). Ladder climbing during battles/menus/hand-offs.
3. Building: all-or-nothing payment, double builds (two presses, prompt removed mid-focus), persistence
   across save/load/long rest/revisits, sites already built on arrival, parts kept out of the tree
   (leaks / double frees), the rest spot becoming the safe spot (menus, save hooks, M06/M07 rules).
4. Saving: schema v7, party validation, migration from every older version, validation of inventory and world.built,
   scene keys (scene_file_path) for built ids, debug supplies flag.
5. Performance & rendering: piece counts / draw calls of the merged kit, lights, outline hulls,
   ghost materials (transparency, tweens), stairs.
6. Tests: important untested behaviour (e.g. the path checks vs the real physics).

If Godot is available, run: godot --headless --path . --import && bash tools/check.sh.

Output: numbered findings with file:line, severity (high/medium/low), problem, concrete fix.
Say "no findings" for an empty category. Do not change files or open a pull request.
```
