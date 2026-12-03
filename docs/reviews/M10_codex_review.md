# M10 Codex review — town grey-box

Reviewer: Codex (Kayed's game1 environment) at `11393c9`; Godot 4.7.2 headless import + `tools/check.sh`
passed on Linux (428 tests, 10 smoke scenes, flow; Xvfb unavailable there, so no screenshots).
Processed by Claude 2026-12-03: every finding checked against the code, a regression test written and
watched failing first, then fixed. Result: 439 tests, gate green.

| # | Finding (severity) | Verdict | Resolution |
|---|---|---|---|
| 1 | A queued plan can demolish a lived-in house and refund it; the queue only rechecked fit + crate (high) | Valid, reproduced (`construction_rules.gd` try_start) | New `TownRules.start_problem()` = every planning rule + full crate, checked before a crate is used or a refund given. Validation refuses a missing day-1 house or any plan/build over one. Test `test_review1_…` |
| 2 | Catch-up assigns builders by the old clock's day, so a worker arriving mid-interval loses shifts (medium) | Valid, reproduced (with a late-arriving builder) | `try_start(st, day)` takes each replayed shift's day; the final check uses the destination day. Test `test_review2_…` |
| 3 | A town clock ahead of the calendar passes validation and freezes construction; unbounded catch-up (high) | Valid, reproduced | `StateSchema.validate` refuses a clock ahead of the calendar (behind is fine: delves). `shifts_between` clamps intervals over 400 days. Tests `test_review3_…` (2) |
| 4 | Saved help on a small build or an ineligible shift grants work; unqueued plans may hold helpers (medium) | Valid, reproduced (small garden got 3 points) | Validation: help only on medium/large builds, on a work shift (morning, or a non-summer afternoon) not yet credited; plans without the word hold no helpers. Crediting re-checks the size rule. Tests `test_review4_…` (3) |
| 5 | An empty plot's hidden crate still wins interaction focus, so the button does nothing (medium) | Valid, reproduced | Focus search skips hidden interactables (`humaid_controller.gd`); a plot with no plan takes its crate off the interaction layer and clears its focus. Test `test_review5_…` (real physics frames) |
| 6 | New Game can enter town with an older run's checkpoint if the fresh write fails; written before Humaid is placed (medium) | Valid | Each run gets a `run_id` flag (`Calendar.start_new_run()`); `rewind_point()` refuses another run's checkpoint. The town writes the week-1 checkpoint after placing Humaid (`ensure_rewind_point()` now returns the error) and tells the player if it fails. Test `test_review6_…` |
| 7 | `town_changed` misses plots changed indirectly and partial progress (low) | Valid, reproduced | `PlotView.refresh()` reports whether what the player sees changed; the scene emits once per changed plot after every update. Test `test_review7_…` |
| 8 | Tests miss invalid saves, real focus at plots, a rewind across construction, a failed New Game checkpoint (medium) | Valid | Added the tests above plus `test_review8_rewind_restores_work_and_materials_together`. A real failed save write isn't simulated; the run_id test covers the risk it guarded (an older checkpoint being used). |
