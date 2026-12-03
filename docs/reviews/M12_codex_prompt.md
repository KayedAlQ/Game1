# Codex review: M12 · Residents, seal & blueprints

Paste into Codex (game1 environment, branch claude/original-3d-action-rpg-v081uu). Send the answer to Claude.

```
You are reviewing milestone M12 of "The Echoes Beneath" (Godot 4.7.2, GDScript): people live in the Well
quarter. 18 residents are defined (10 live there on day 1 in the 3 day-1 houses; rescued ones arrive when
their person comes home — Khalfan first). Each needs a home and one job (elders/children need no job and may
take a light role). A district checklist (wishes in chains of 1–3, district needs, a story goal, a hidden
goal revealed by an old drawing in Layer 1) ticks LIVE (a tick can be lost and comes back); the first tick
gives one-time rewards (bond points for wishes, an unlocked building). Seal strength = ramp water gate ×
(70% fit + 30% checklist) − a small capped penalty, shown as a word + 0–100. Al-Muhsin's blueprints are a
ghost overlay ([B]/(Y)) with no hidden bonus; alignment (water to the Well + his favoured household housed
where he put them) is derived, hidden, for the endings. The M10 stand-in helper neighbours became real
residents. Save schema v13 adds town.residents, town.checklist_done, town.wish_step and bond points.
Read design/gdd/residents-seal.md (approved) and docs/milestones/M12_residents_seal.md (incl. "Claude's
defaults"), and the 2026-12-03 DECISIONS rows.

Review ONLY the M12 changes:
- data: scripts/data/{resident_def,checklist_item_def,seal_balance,blueprint_def}.gd, tools/make_residents.gd,
  data/residents/*.tres, data/checklist/*.tres, data/balance/seal.tres, data/town/blueprints/*.tres;
  scripts/data/building_def.gd (locked), tools/make_town.gd (arish seat; helper workers removed),
  data/town/buildings/arish_seat.tres
- logic: scripts/logic/resident_data.gd, resident_rules.gd, checklist_rules.gd, seal_rules.gd,
  blueprint_alignment.gd; scripts/logic/town_rules.gd (residents in new_town, lived-in by people, locked
  buildings, helper_candidates from residents, validation), construction_rules.gd (vacate work on replace),
  town_data.gd, state_schema.gd + save_migrations.gd (v13)
- scenes/UI: scripts/ui/quarter_board.gd (bulletin board of cards, playtest 1), scripts/player/camera_rig.gd (frees a captured mouse for menus, playtest 2), scripts/town/blueprint_overlay.gd, scripts/town/al_nadra.gd (board,
  resident figures + talk, overlay toggle, arrival/tick/lost messages, demo shots), scripts/town/plot_view.gd,
  scenes/town/al_nadra.tscn (help line), scripts/dungeon/layer1_section_a.gd (the old drawing), tools/check.sh
- tests: tests/logic/test_residents.gd, tests/town/test_quarter.gd, and the M10/M11 tests changed for residents

Look for, in priority order:
1. Rules: homes/jobs capacity and kinds, leads' fixed trades, elders/children, light roles, arrivals
   (once, only when home), lived-in rules vs replace/remove, workplace removal/replacement ending jobs, helpers
   now drawn from residents (busy rules, paused jobs), unhoused/jobless counts.
2. Checklist: live ticks vs first-tick records, rewards given exactly once (bond points, unlocks), wish chains
   (advance, appear, lost earlier wishes), hidden goals before/after reveal, unlocked buildings in planning,
   conditions' edge cases (empty districts, dry vs watered, neighbours).
3. Seal: F1–F6 numbers (ramp, fit weights, penalty cap, checklist denominator), no blueprint term, words and
   bands, determinism; alignment derived correctly and never read by the seal.
4. Saving: v13 migration and validation (unknown/absent residents, homes/jobs over slots or of the wrong kind,
   roles, checklist ids/days, wish steps, bonds), interplay with v11/v12 rules, rewind.
5. UI: board/people/talk pages (paths back, disabled reasons, readable texts), the overlay, messages, focus
   and modality; then important untested behaviour.

If Godot is available, run: godot --headless --path . --import && bash tools/check.sh.

Output: numbered findings with file:line, severity (high/medium/low), problem, concrete fix.
Say "no findings" for an empty category. Do not change files or open a pull request.
```
