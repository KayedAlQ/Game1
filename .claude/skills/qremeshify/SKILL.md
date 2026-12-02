---
name: qremeshify
description: Turn messy or triangulated meshes (sculpts, draped cloth, decimated scans of our own models) into clean quad topology with the QRemeshify Blender add-on, before decimating to the game budget and rigging. Use on Kayed's PC in Blender (with blender-mcp or by hand).
---

# QRemeshify (quad remeshing in Blender)

Free Blender extension (GPL-3) wrapping QuadWild with the Bi-MDF solver.
Repo: https://github.com/ksami/QRemeshify · downloads: its GitHub Releases or Gumroad.

**Where it runs:** Kayed's PC. The author tests on **Windows** (Linux/macOS "still testing"); the
add-on loads native QuadWild libraries per OS. Not installed in the cloud — cloud scripts use
Blender's built-in Remesh/Decimate instead.

**Install:** Blender 4.2+ → Edit → Preferences → Add-ons → ⌄ → *Install from Disk…* → the zip → tick
it. Use from the 3D view **N panel** in **Object mode**.

## When to use it
- Draped garments from `garmentcode` / Blender cloth, sculpted props, boolean-heavy blockouts —
  anything that needs to deform well in animation.
- Not for simple hard-surface props built from primitives (already clean).

## Recipe
1. **Save first** (Ctrl+S). Remeshing can take a long time and can't be cancelled cleanly.
2. Reduce input first: high-poly input is slow — Decimate to ~20–50k tris before remeshing.
3. Guide the flow: mark **seams/sharp edges** along garment hems, seams, eye/mouth loops; use
   material or face-set boundaries for panels.
4. Settings: symmetry on for characters (X); *Detect Sharp* on (cheap); *Preprocess* and
   *Smoothing* only if the result is broken (both are slow).
5. After: check for poles in deforming areas (shoulders, elbows, hips), then Decimate (Un-Subdivide
   or Collapse) to the budget (~3–5k tris per character), UV, paint, rig, export .glb.
6. Record what worked (settings per asset type) in docs/ART_STYLE.md so the next asset is faster.
