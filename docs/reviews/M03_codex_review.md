# M03 Codex review: results & resolution (2026-12-01)

Reviewer: Codex (cloud), commit `5b5a265`. 50 tests + smoke + flow passed; screenshots skipped (no Xvfb).
Claude verified each finding; regression tests were written first (6 failed before the fixes).

| # | Finding (severity) | Verdict | Resolution |
|---|---|---|---|
| 1 | Step-up lifts before a landing is established (medium) | Valid | After the step-top ray + headroom checks, the CAPSULE is swept down from the raised pose advanced one capsule radius (centre over the tread) and must land on walkable floor at the step height before the lift commits. Capsule radius read from the shape. Tests: low ceiling (no lift), 5 cm thin lip (always grounded), stairs end grounded. (First attempt advanced only 0.17 m: the rounded base probed the edge and rejected the last step when running; caught by the stair test.) |
| 2 | Speed varies on slopes (low) | Valid | `floor_constant_speed = true`; test |
| 3 | Camera boom collision stale between physics ticks; pivot can lag into geometry (high) | Valid | SpringArm3D removed. Boom swept with `cast_motion` **every render frame** in `_process`; a pivot overlapping geometry snaps to the target's head. Tests: orbit into a wall within one render frame with no physics tick → camera not inside geometry; pivot inside a block → camera clear. (A test first swung the wrong way; fixed in the test.) |
| 4 | SpringArm margin ignored with a sphere shape (low) | Valid | Sweep sphere sized from the near-plane corners (FOV + aspect) + 0.08 m clearance |
| 5 | Recenter fights manual look; mouse uses `relative` (low) | Valid | `user_look()` cancels the recenter tween; mouse uses `screen_relative`; test |
| 6 | Deadzone applied twice (medium) | **Valid, confirmed by Codex** | `get_vector(..., 0.0)`; Locomotion keeps the single radial deadzone; test pushes `move_forward` at 0.25 through real actions |
| 7 | Start (pause) does nothing (medium) | **Valid, confirmed by Codex** | Courtyard handles `pause` and `ui_cancel` in one place: release a captured mouse, else `back_requested` → boot. Test for both actions. **Action scoping** (RB = run in exploration vs a battle action) is deferred to **M05** (battle core), noted in that milestone |
| 8 | Interaction through walls; focus flicker (medium) | Valid | Line of sight from eye height to `Interactable.interaction_point()` (world layer only), re-checked at activation; 0.25 m hysteresis before switching targets; test with a wall |
| 9 | Focus visible while input disabled; event not consumed; prompt always `[E]` (medium) | Valid | Setting `input_enabled = false` clears focus; accepted activation calls `set_input_as_handled()`; new `InputHints` autoload shows `[E]` or `(A)` per last-used device. Tests: exactly one activation per press, none while disabled; binding hint |
| 10 | Tests bypass input dispatch; missing edge cases (medium) | Valid | Added: real-action partial stick, low ceiling, thin lip, ledge descent, grounded after stairs, Start/Esc routing, single activation, LOS, render-frame camera clearance, recenter cancel. 50 → 63 tests |
