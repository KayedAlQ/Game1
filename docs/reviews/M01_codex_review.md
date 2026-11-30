# M01 Codex review: results & resolution (2026-11-30)

Reviewer: Codex (cloud), commit `62d1c99`. All 9 GUT tests and the smoke run passed on Linux.
Each finding was checked by Claude before acting.

| # | Finding (severity) | Verdict | Resolution |
|---|---|---|---|
| 1 | `SceneRouter.go_to` discards errors (low) | Valid | Returns `Error`, warns on missing scene, logs failures; test added |
| 2 | check.sh test step accepts incomplete runs (high) | Valid; **reproduced**: unparseable test files were skipped and GUT still exited 0 | Gate now requires tests > 0, tests == passing, and no SCRIPT ERROR / Parse Error / ERROR lines |
| 3 | Smoke accepts 0 scenes; doesn't cover main scene or navigation (medium) | Valid | smoke.gd fails on empty list; check.sh verifies exact scene count; new `tools/smoke_flow.gd` boots `run/main_scene`, presses Perf, sends ui_cancel, checks return |
| 4 | Screenshot can pass after a script error (medium) | Valid | Error check on every screenshot log; old PNG deleted first; file must exist. (Immediately caught an ALSA audio error → screenshots now use `--audio-driver Dummy`) |
| 5 | Untyped `%` node access; untyped test cast (low) | Valid | Typed `@onready` Label/Button; test casts to the perf script type |
| 6 | Implicit integer division (low) | Valid | Shared mesh counted once × instances; explicit, commented `@warning_ignore` |
| 7 | Save boundary validation / version authority (medium) | Valid, **deferred to M04** | Added to `docs/milestones/M04_save_load.md` |
| 8 | Perf numbers mix shadow and colour passes; orbit varies view (medium) | Valid (Kayed's 116 FPS stays the worst-case number) | Perf scene: **O** fixed camera pose, **S** shadows on/off; overlay labels counts as "all passes" |
| 9 | Frame ms derived from FPS hides slow frames (medium) | Valid | `FrameStats` (rolling 300 frames): median + p95 real frame time; overlay shows viewport size and VSync; tests added |

**Gate verified by fault injection:** broken test file → FAILED; runtime error in a scene → FAILED;
broken Perf-button navigation → FAILED; restored → CHECK OK.
