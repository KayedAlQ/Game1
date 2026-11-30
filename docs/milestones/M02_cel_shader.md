# M02 · Cel-shader & outlines

**Phase:** Foundations · **Depends on:** M01 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
Our look in its rawest form: a toon shader with 2–3 hard bands and cool tinted shadows, an inverted-hull outline, and a 'withered' parameter that drains colour, shown on primitives in a test scene.

## Task checklist
- [ ] `toon.gdshader`: 3 light bands (lit / shade / rim), shadow tint uniform (default blue-violet), palette-strip albedo, receives the directional shadow
- [ ] `outline.gdshader`: inverted-hull second pass, dark coloured (not black), width scales with distance, clamp max
- [ ] `withered` uniform (0–1): desaturate + flatten bands + bone-white tint; tweenable
- [ ] `ToonMaterialFactory` (`scripts/components/toon_material.gd`): `static func make(palette: Texture2D, palette_index: int, outline: bool) -> Material`
- [ ] Test scene `scenes/main/shader_lab.tscn`: primitives in each palette colour, a slider for `withered`, a moving light, the debug overlay
- [ ] First palette strip `assets/textures/palettes/town.png` (8–12 colours from ART_STYLE)
- [ ] Screenshot pair (restored vs withered) checked against ART_STYLE
- [ ] Perf note in the overlay: outline cost on/off
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M02_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `assets/shaders/toon.gdshader`
- `assets/shaders/outline.gdshader`
- `assets/textures/palettes/town.png`
- `scripts/components/toon_material.gd`
- `scenes/main/shader_lab.tscn`
- `tests/components/test_toon_material.gd`
- `tools/check.sh (add shader_lab to smoke list)`

## Model / tool routing
| Who | Does |
|---|---|
| Opus | shader design + art direction check |
| Sonnet | lab scene + factory |
| Haiku | palette strip from ART_STYLE hex list |
| Codex (Kayed's PC) | milestone review |

## Acceptance criteria
- Bands are hard-edged with tinted (never black) shadows
- Outlines visible on primitives, not on the ground
- `withered` 0→1 visibly drains colour and flattens shading
- Works identically in cloud screenshots and on the PC
- `check.sh` green

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. Pull; open the project; **F5** → boot → **Shader lab**.
2. Drag the **Withered** slider from 0 to 1 and back. Does it look like colour draining from the world?
3. Tell me: are the bands, shadow colour and outline thickness the look you want? Screenshot anything you'd change.
