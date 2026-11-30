# Codex review: M02 · Cel-shader & outlines

Paste into Codex (cloud, environment for kayedalq/game1, branch claude/original-3d-action-rpg-v081uu).
Send the answer to Claude. Reference screenshots: `docs/reviews/screens/shader_lab_{restored,withered}.png`.

```
You are reviewing milestone M02 of "The Echoes Beneath" (Godot 4.7.2, GDScript, Compatibility
renderer / OpenGL 3.3, target GPU GTX 980). Read docs/MASTER_PLAN.md §5.1, docs/ART_STYLE.md
("Rendering" and "Colour") and docs/milestones/M02_cel_shader.md for intent.

Review ONLY the M02 changes:
assets/shaders/toon.gdshader, assets/shaders/outline.gdshader,
assets/textures/palettes/town.png (12x1 palette strip; see docs/art/PALETTE_TOWN.md),
scripts/components/toon_material.gd, scripts/main/shader_lab.gd, scenes/main/shader_lab.tscn,
scenes/main/boot.tscn + scripts/main/boot.gd (new Shader lab button),
tools/screenshot.gd (new prop=value args), tools/check.sh (extra screenshots),
tests/components/test_toon_material.gd.

Look for, in priority order:
1. Shader correctness in the Compatibility (GLES3) renderer: light() semantics (LIGHT_COLOR,
   ATTENUATION, DIFFUSE_LIGHT/SPECULAR_LIGHT accumulation across multiple lights, PI scaling),
   anything unsupported or that would differ on an NVIDIA GTX 980 vs Mesa llvmpipe.
2. Outline (inverted hull): artifacts with hard-edged normals, non-uniform scale, skinned meshes
   later (M36), depth issues, shadow casting from the hull, per-instance cost; is next_pass the
   right approach vs alternatives at this budget?
3. ToonMaterial API: will it scale to hundreds of objects (material/shader instance sharing,
   batching, per-district withered control later in M19)? Any leaks or redundant allocations?
4. Tooling: can tools/screenshot.gd prop=value parsing or the check.sh EXTRA_SHOTS loop
   misbehave (word splitting, quoting, Windows Git Bash)?
5. Tests: what important behaviour is untested?

If Godot is available, run: godot --headless --path . --import && bash tools/check.sh
(screenshots need Xvfb; skip if absent and say so).

Output: numbered findings with file:line, severity (high/medium/low), problem, concrete fix.
Say "no findings" for an empty category. Do not change files or open a pull request.
```
