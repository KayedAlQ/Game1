---
name: effekseer-vfx
description: Make and play visual effects for The Echoes Beneath with Effekseer (free VFX editor) and the EffekseerForGodot4 plugin — battle hits, Echo magic, George's water, surges, building pops — or fall back to Godot's own particles. Use when an effect needs designing, adding to a scene, or performance-checking.
---

# Effekseer VFX

**Effekseer** is a free (MIT) particle-effect editor (Windows/macOS app). Effects are authored there
as `.efkefc` files and played in Godot by the **EffekseerForGodot4** plugin (GDExtension, C++).
Docs: https://effekseer.github.io/Help_Godot/v4/en/ · plugin: github.com/effekseer/EffekseerForGodot4.

## Facts checked (2026-12-02)
- Plugin 1.80.x is built against godot-cpp 4.6 and **requires Godot 4.6+** (release notes). Our
  Godot is **4.7.2** — in range but **not yet verified**; the Compatibility (OpenGL 3.3) renderer we
  use is **not documented either way**. Run the compatibility test below before relying on it.
- Pre-built binaries: Windows x86/x64, macOS, Linux x86/x64, Android, iOS, Web.
- 3D: `EffekseerEmitter3D` (a `VisualInstance3D`; respects layer masks). Inspector: Effect, Autoplay,
  Paused, Speed, Color. One-shots: `EffekseerSystem.spawn_effect_3d(effect, parent, xform)` spawns an
  emitter that deletes itself when done; `EffekseerSystem.stop_all_effects()`,
  `get_total_instance_count()`.
- `.efkefc` imports as an `EffekseerEffect` resource with its textures/models/materials as
  sub-resources; an Import-tab **scale** fixes effects that come in too small.
- The cloud session can't download GitHub release binaries (proxy) or run the editor: **installing and
  authoring happen on Kayed's PC**; the cloud wires effects into scenes and tests around them.

## Install (Kayed's PC, once)
1. Download the latest release zip from the plugin's GitHub Releases page.
2. Copy its `addons/effekseer/` into the project's `addons/`. Project Settings → Plugins → enable
   "Effekseer for Godot".
3. **Compatibility test** (before committing the plugin): a scene with one `EffekseerEmitter3D` playing
   a sample effect from Effekseer's own samples; run with our Compatibility renderer (F5). Check: it
   shows, depth-sorts against walls, no errors in the Output panel, and the F3 perf HUD frame time.
   Pass → commit `addons/effekseer/` (binaries included) and note the version in `docs/TOOLING.md`.
   Fail → use the fallback below and record why.
4. Download the **Effekseer editor** (effekseer.github.io) for authoring.

## Making an effect
1. Author in the Effekseer editor; save `.efkefc` + textures under `assets/vfx/<name>/` (keep each
   effect's files together so the import links its sub-resources).
2. Art direction (docs/ART_STYLE.md): cel-shaded, painterly, readable. Few large shapes over many
   tiny particles; flat colours from the palette strips (`assets/textures/palettes/town.png`);
   stepped/hard-edged alpha rather than soft fog; short lifetimes (0.2–0.8 s for hits); one accent
   colour per effect. Dungeons: desaturated with one accent. Magic is **stolen life** — it should
   feel slightly wrong, never holy; no religious symbols or script in effects (`cultural-care`).
3. Budget (GTX 980, 1080p, Compatibility renderer): keep overdraw low (big additive quads are the
   cost), ≤ ~2–4k particles on screen in battle, check `get_total_instance_count()` and the F3 HUD.
   Project Settings → Effekseer has instance/square/draw max counts (defaults 4000/16000/256).

## Using it in the game
- Persistent effects (a glowing blueprint, the Well's shimmer): an `EffekseerEmitter3D` child with
  Autoplay on.
- Event effects (a hit, a build pop, a skill):
  `EffekseerSystem.spawn_effect_3d(load("res://assets/vfx/hit/hit.efkefc"), parent, xform)` from the
  code that owns the event (battle_controller's damage/heal events, BuildMode.placed,
  SalvageNode.take, FieldEnemy.on_struck). Keep effect paths in data (e.g. on AbilityDef) rather than
  hard-coded where several things share one.
- Pause menus pause the tree; check effects respect it (emitter `paused`) or call
  `set_paused_to_all_effects()` when a modal opens.
- Tests (GUT, headless): don't depend on the plugin being present unless it's committed; guard with
  `ClassDB.class_exists("EffekseerEmitter3D")` and test the event → spawn wiring with a fake.

## Fallback: Godot particles
If the plugin fails the compatibility test (or an effect is trivial), use Godot's own
`GPUParticles3D` / `CPUParticles3D` (both work in Compatibility) with an unshaded material using the
palette texture, flipbook or hard-alpha textures, and `ToonMaterial` for meshes. Same art direction
and budget rules. CPUParticles3D is the safest on old drivers.
