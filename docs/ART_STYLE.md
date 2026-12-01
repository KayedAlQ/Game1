# Art Style Guide — DRAFT (v0.1, 2026-11-30)

> Status: draft. Gets finalised after the story and world are decided (Phase 1),
> because the world's palette and motifs come from the story. Reuse the
> **Prompt block** below in every art prompt (image model or Blender brief).

## Setting look (Emirati-coded oasis)
- Coral-stone/mud-brick, wind towers, palm groves, falaj channels, carved doors, lanterns,
  geometric tile and textile patterns as accents.
- Emirati heritage details: *al sadu* weave patterns, *talli* embroidery, falconry gear,
  the *battoola* on older women, dallah coffee pots, Al Ain-style aflaj.
- Town palette: warm sand, terracotta, palm green, turquoise/teal tile, indigo, brass/gold.
- Withered [Kayed, M02 playtest]: **darker and higher-contrast, not washed out**: ash and charcoal,
  deepened shadows (gaunt, hollow shapes), ~25% of the original hue survives as a sickly tint,
  near-charcoal outlines; bruised-violet fog.

## Mood
Cosy-but-adventurous. Warm, saturated, hand-crafted. A world that feels lived-in
and worth rebuilding. Dungeons are moodier but never grim-dark.

## Rendering
- **Cel-shading:** 2–3 hard light bands (lit / shade / optional rim). Shadows tinted
  cool (blue-violet), never pure black.
- **Outlines:** dark coloured (not black) inverted-hull outlines on characters,
  enemies and interactive props. Width scales slightly with camera distance.
- **No PBR.** Flat colours or soft 2-stop vertical gradients via palette textures.
- Light bloom on emissives only; soft fog for depth.

## Shapes
- Low-poly, chunky, readable silhouettes. Slightly exaggerated proportions
  (characters ~5–6 heads tall, big hands/feet, expressive heads).
- Bevelled, rounded edges; slightly wonky architecture (nothing perfectly straight).
- Each faction/area gets a signature shape language (defined in Phase 1).

## Colour
- High saturation in towns, desaturated + one accent hue in dungeons.
- Palette per area, 8–12 colours, stored as a 1-px-tall palette strip texture.
- Warm key light (golden afternoon) / cool shadows by default.

## Character technique [Kayed, 2026-12-01]
Principles learned from studying classic PS2-era cel-shaded JRPG characters (technique only;
no shapes, textures or designs are copied; our characters come from CHARACTER_DESIGN.md).
- **Low poly, silhouette first:** ~3–5k triangles per main character; spend triangles on
  hair, hands and silhouette, not on faces or flat clothing.
- **Small hand-painted textures with the shading painted in:** 128–256 px per sheet; soft
  gradients on skin, painted highlights on leather/metal/gold, darker creases and folds,
  cheek blush. Our toon bands, violet glaze and outlines sit **on top** of the painted texture.
- **Faces are painted textures; expressions are texture swaps** (no facial rig): neutral,
  smile, worried, angry, crying, eyes-closed, and **blank/controlled** (Maitha, Ch4).
  Eyes, brows and mouth live on the face texture.
- **A few texture sheets per character, split by region** (e.g. body/clothes, hair+hands,
  boots/props, face), one material each.
- **Environments/props keep palette strips** (cheap, consistent, re-colourable per area).

## Texture rules
- 256–512 px atlases, palette strips or simple painted gradients.
- Painted (image model) art only for: skies/backdrops, UI frames & icons,
  character portraits, title/key art.

## Prompt block (paste into every image prompt)
```
Style: hand-painted cel-shaded JRPG art, warm saturated colours, soft painterly
gradients, clean shapes, cosy and adventurous mood, Emirati oasis setting (palms, coral-stone and mud-brick, wind towers), golden-hour key light with
cool blue-violet shadows, no photorealism, no text, no logos, original design.
```

## Do-not list
- No imitation of any specific existing game's characters, logos, UI, or locations.
- No religious buildings or practices as horror or enemy imagery; no Orientalist clichés
  (no flying carpets, genie lamps, generic 'Arabian Nights' look).
- No photoreal textures, no grime/noise maps, no pure black shadows.
