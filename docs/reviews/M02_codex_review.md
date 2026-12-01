# M02 Codex review: results & resolution (2026-12-01)

Reviewer: Codex (cloud), commit `1059d1f`. 19 tests + smoke + flow passed; screenshots skipped (no Xvfb).
Each finding was verified by Claude before acting; two were reproduced with new render tests.

| # | Finding (severity) | Verdict | Resolution |
|---|---|---|---|
| 1 | Local lights add a shade floor where attenuation is 0 (high) | **Valid, reproduced**: with a lantern in view, the old shader lit the whole ground far past the 3 m range in flat bands. (Subtlety: a first test passed wrongly because the renderer culls lights outside the camera frustum; the test now keeps the lantern in view and compares only pixels outside its range.) | Key (directional) light keeps the 3 toon bands + glaze + rim; local lights get a soft 2-band fill × ATTENUATION (no floor/glaze/rim). Render test `lantern_fade_test`: old shader FAILS (diff 0.286), new PASSES (0.000) |
| 2 | Overlapping lights stack the full toon response (medium) | Valid | Same fix as #1 |
| 3 | Outline hull casts an expanded shadow (high) | **Valid, reproduced**: shadow 3.6× larger with outlines | Outlines are now a separate child `OutlineHull` MeshInstance3D (shares mesh/skin) with **shadow casting off**, never `next_pass`. Render test `outline_shadow_test`: identical shadows on/off. Bonus: lab draws 164 → 128 |
| 4 | Scale compensation skews direction; zero-scale NaN (medium) | Valid | Extrude in view space along `MODELVIEW_NORMAL_MATRIX * NORMAL` (normalised, zero-safe); `POSITION` written directly. M36 note kept: smooth/welded normals + matching skin on the hull |
| 5 | Lab toggle doesn't isolate outline cost (medium) | Valid | Toggling outlines pauses the light; overlay hint |
| 6 | Per-object materials won't scale (medium) | Valid | **Shared materials** per (palette, index, group); `set_group_withered(group, v)` updates a district's handful of materials; new materials join their group's current withered value; `apply()` idempotent |
| 7 | Factory can't select UV palette mode (medium) | Valid | `ToonMaterial.UV_PALETTE = -1` passes through to both passes; tested |
| 8 | Screenshot overrides fail silently / can hang (medium) | Valid | Strict parsing: positive frame count, property must exist, value type must match, else exit 1. Fault-injected: typo'd prop, bad value, frames=0 → all FAIL |
| 9 | `$props` string splitting in check.sh (low) | Valid | Parsed into a bash array, passed as `"${props[@]}"` |
| 10 | No rendered-output checks (medium) | Valid | `tools/image_compare.gd` + IMAGE_CHECKS in check.sh: withered must be ≥0.15 less saturated; outline on/off shadows equal; lantern off/on identical outside range |

**Also found while testing (not in the review):** shadow acne. The toon bands snapped faint self-shadowing
into hard stripes across the ground. Fixed with `shadow_bias 0.15`, `shadow_normal_bias 2.5` on the sun
(lab, perf, tests). Standard for all future suns.
