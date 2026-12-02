# M06 Codex review: results & resolution (2026-12-02)

Reviewer: Codex (cloud), commit `30238ec`. 198 tests + 7 smoke scenes + flow passed; screenshots
skipped (no Xvfb). Codex reproduced #1, #5 and #7. Claude verified every finding against the code,
wrote regression tests, then fixed. 198 → 214 tests.

| # | Finding (severity) | Verdict | Resolution |
|---|---|---|---|
| 1 | Loading during the battle fade still enters battle; input live during the fade (high) | **Valid, reproduced** — `fade_to` while fading called `go_to` at once and the old tween still fired | SceneRouter owns ONE transition: requests during a fade are refused (`is_transitioning()`, `fade_to` → false, `resume_saved` → `&"busy"`); the pause menu refuses Load mid-transition; the room blocks menus/input during any hand-off. Test with real fade tweens (`simulate_fades`) |
| 2 | Battle setup/return data overwritable; failed scene change leaves the hand-off populated (medium) | Valid | `start_battle` returns a **token** stored in both records and is refused while a hand-off is pending; `finish_battle(result, token)` ignores stale/unknown tokens; a failed scene change clears the hand-off and emits `transition_failed`, and the room gives control back. Refused battles release the enemy's engagement. Tests |
| 3 | Safe-spot and pause menus each own `paused`; "Go back to town" closes before the router owns the hand-off (medium) | Valid | `PauseLock` tokens shared by both menus (paused until every owner releases); the safe-spot menu emits `town_requested` BEFORE closing; the room freezes Humaid and all enemies first. Tests |
| 4 | One swing can resolve two enemies; disabling input leaves the swing armed (medium) | Valid | `claim_strike()`: the hit check and enemy contact share one claim per swing; `input_enabled = false` clears the hit window. Tests (two outclassed crawlers → one rout; disarm) |
| 5 | A save can "load" with an unusable destination (high) | **Valid, reproduced** | `resume_saved` accepts only known field scenes (`FIELD_SCENES` + exists) with a position; anything else (unknown/battle scene, old save without a place) goes to town (`&"fallback"`). Tests |
| 6 | Validator accepts values gameplay clamps (99 short rests, level > 99) (low) | Valid | `validate()` uses the gameplay limits (`PartyVitals.SHORT_RESTS_PER_DELVE`, `Progress.MAX_LEVEL`); omitted HP stays valid (= full). Test |
| 7 | Hammer engages through a solid wall (high) | **Valid, reproduced** | Strike candidates need a clear world ray from Humaid's chest to the enemy; step-up stays off during the lunge. Test (wall between) |
| 8 | Fleeing crawler runs in place against a wall forever; chase steers through lost LOS (medium) | Valid | Flee must gain 0.3 m per second: else it tries one side along the wall, then the other, then gives up. Chase out of sight heads for the last seen point. Tests |
| 9 | First mouse click order-dependent (low) | Valid | Camera marks the capture click handled. |
| 10 | Router tests bypass the real transition path; missing strike/wall/migration cases (medium) | Valid | Added: overlapping battle + load with real fades, token mismatch, stale battle after load, fallback resume, failed transition, wall occlusion, one-swing-one-rout, swing disarm, cornered flee, last-seen chase, v4 file → v5 → carried Grit into battle, range validation, PauseLock, town hand-off freeze, refused battle. |

Not changed: scene-changing tests with `navigate = true` (they would replace GUT's own scene);
`simulate_fades` runs the real tweens and the one-transition rule instead.
