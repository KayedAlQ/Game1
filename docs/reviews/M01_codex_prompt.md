# Codex review: M01 · Project skeleton

Paste this into Codex, opened in the Game1 folder on branch `claude/original-3d-action-rpg-v081uu`.
Save Codex's answer as `docs/reviews/M01_codex_review.md`, then commit and push (or paste it to Claude).

```
You are reviewing milestone M01 of a Godot 4.7.2 (GDScript, Compatibility renderer) game,
"The Echoes Beneath". Read docs/MASTER_PLAN.md §5–6 and docs/milestones/M01_project_skeleton.md
for intent. Review ONLY the M01 files:

project.godot, scenes/main/boot.tscn, scripts/main/boot.gd,
scripts/autoload/{event_bus,game_state,save_service,scene_router}.gd,
scenes/main/perf_baseline.tscn, scripts/main/perf_baseline.gd,
scenes/ui/debug_overlay.tscn, scripts/components/debug_overlay.gd,
tools/check.sh, tools/smoke.gd, tools/screenshot.gd, .gutconfig.json, tests/**

Do NOT review addons/gut (third-party, vendored).

Look for, in priority order:
1. Godot 4.7 API misuse or deprecated calls; anything that breaks on Windows (paths,
   line endings, case sensitivity, bash-only assumptions in tools/check.sh).
2. Holes in tools/check.sh as a gate: can a failing test, a script error, or a broken
   scene still end in "CHECK OK"?
3. Typed-GDScript issues, missing types, warnings that will be noisy later.
4. Architecture risks against MASTER_PLAN §5.2 (autoload order, GameState shape,
   EventBus usage) that will hurt M04 (save/load) or later milestones.
5. Anything in the perf baseline that makes its numbers misleading for a GTX 980.

Then actually run the project headless if you can:
  godot --headless --path . -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json

Output: a numbered list of findings, each with file:line, severity (high/medium/low),
the problem, and a concrete fix. Say "no findings" for a category with none.
Do not change any files.
```
