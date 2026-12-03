# Codex review: M13 · Majlis & basic bonds

Paste into Codex (game1 environment, branch claude/original-3d-action-rpg-v081uu). Send the answer to Claude.

```
You are reviewing milestone M13 of "The Echoes Beneath" (Godot 4.7.2, GDScript): the Well quarter's majlis lies
in ruins on its own fixed plot on the square (house-sized, 8 work points; "Rebuild the majlis" is a checklist
story goal; it can be rebuilt/repaired but never replaced or removed). Once rebuilt it opens each evening:
Humaid walks in (free), sees who is gathered (Mahra, Umm Saif, every resident living in the quarter) with
each bond's word + number + points to the next tier, and sits with one person: their next talk (v0 JSON,
fixed order, each once, 2–3 answers, every effect 0…3 — bonds only go up) or, once talks are used up / for
residents without talks, a quiet evening (+1). The evening (calendar `social`) is spent only when a sitting
ends; backing out before an answer costs nothing. Points: sitting = G_sit 2 + the answer's effect; cap 100;
tiers at [10, 25, 45, 70, 100] (data/balance/bonds.tres). Checklist wishes now add bond points through the
cap. "Rest until evening" at Umm Saif's house is a stand-in until M14. Save schema v14 adds `talks`
({person: {seen, quiet}}); bonds may name Mahra and Umm Saif.
Read design/gdd/majlis-bonds.md (approved) and docs/milestones/M13_majlis_bonds.md (incl. "Kayed's answers"
and "Claude's defaults"), and the 2026-12-03 "M13 setup" DECISIONS row.

Review ONLY the M13 changes:
- data: scripts/data/bond_balance.gd, scripts/data/plot_def.gd (fixed), data/balance/bonds.tres,
  data/conversations_v0/*.json, tools/make_town.gd (majlis building + fb_majlis plot), tools/make_residents.gd
  (story_majlis, bonds.tres), data/town/**, data/checklist/story_majlis.tres
- logic: scripts/logic/bond_rules.gd, conversation_data.gd, majlis_rules.gd; town_rules.gd (fixed plot: plan /
  remove refused once built), town_data.gd (majlis in BUILDING_ORDER), checklist_rules.gd (wish gains via
  BondRules; bond validation moved), resident_data.gd (CHECKLIST_ORDER), state_schema.gd + save_migrations.gd (v14)
- scenes/UI: scripts/town/majlis_room.gd (the room inside, seats, Sit / Leave points), scripts/ui/majlis_talk.gd
  (guest list + conversation card), scripts/town/al_nadra.gd (enter/leave/sit, finishing a sitting, indoor
  light, plot press → door, majlis demo), scripts/town/plot_view.gd (ruins, prompts),
  scripts/ui/safe_spot_menu.gd + scripts/autoload/calendar.gd (rest until evening), scripts/autoload/event_bus.gd
  (bond_changed), scripts/ui/quarter_board.gd (bond word + number on profiles), tools/check.sh (shots)
- tests: tests/logic/test_bonds.gd, tests/town/test_majlis.gd, tests/logic/test_town_data.gd, test_residents.gd

Look for, in priority order:
1. Bonds: only up (negative refused, unknown people refused, cap), tiers/words/to-next at the edges, wish gains
   given once and capped, the view's wishes (active + done), signal emitted with the right values.
2. Majlis rules: ruins vs evening vs missed moon ordering; one sitting a day; talks in order and once;
   finish_talk with a wrong person / seen talk / bad choice changes nothing; quiet-evening index and {name};
   guests (absent rescued people excluded); the fixed plot (plan/replace/remove/cancel/changing a plan).
3. Saving: v14 migration and validation (unknown people/talks, quiet < 0, points over the cap, seen talks of
   another person), rewind restoring bonds and talks, old saves with a majlis plot missing.
4. Scene/UI: entering/leaving (position, indoor light restored, guest list hidden), the card's phases (Esc only
   before an answer; result after the reply; focus; modality with other menus), the evening spent exactly once,
   saving while inside the room, the board's bond line.
5. Content: cultural care (hospitality with dignity, no clichés, Mahra's "ice" voice, Humaid kind and nervous,
   Umm Saif's single fair clue), then important untested behaviour.

If Godot is available, run: godot --headless --path . --import && bash tools/check.sh.

Output: numbered findings with file:line, severity (high/medium/low), problem, concrete fix.
Say "no findings" for an empty category. Do not change files or open a pull request.
```
