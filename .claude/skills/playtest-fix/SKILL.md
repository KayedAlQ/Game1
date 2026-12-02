---
name: playtest-fix
description: Turn Kayed's playtest feedback into verified fixes — find the real cause before changing anything, write tests, fix, gate, record decisions, report how to re-test. Use whenever Kayed reports how something felt or behaved in a playtest.
---

# Playtest feedback → fix

Kayed's words are the requirement; his feel is the ground truth. But the cause he names may not
be the real cause — find it first.

1. **Restate** each point as a concrete, testable behaviour. If a point is a design choice with real
   alternatives, give a recommendation and proceed unless it's genuinely his call (then ask once).
2. **Find the real cause** before editing. Measure instead of guessing:
   - simulate (e.g. 40 seeded battles showed the M06 "unwinnable ambush" was fair — the cause was in
     the field: chase speed > walk speed);
   - read the numbers (speeds, arcs, timings, costs) and compare with the player's options;
   - reproduce in a test or a scratch screenshot (`godot-screenshot` skill).
3. **Test first**: a regression test that fails for the reported problem.
4. **Fix** in the smallest place that owns the rule (pure logic in `scripts/logic/` over scene code).
   Keep tuning numbers as named constants with a comment citing the playtest.
5. **Watch for side effects** existing tests reveal — they are often real bugs (e.g. the lunge
   carrying Humaid past the battle hand-off).
6. **Gate green** (see `milestone` skill), check a screenshot if visuals changed.
7. **Record**: DECISIONS.md row for every choice Kayed made; "Playtest N changes" in the milestone
   file; PROGRESS.md line with the new test count. If the change touches files the Codex prompt
   doesn't list, update the prompt.
8. **Commit + push**, then report in plain language: what changed, why (the real cause), the
   tunable numbers, and step-by-step how to re-test. List anything still open.
