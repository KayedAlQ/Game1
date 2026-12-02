---
name: blender-mcp
description: Drive Kayed's live Blender (Windows PC) through the Blender MCP server — inspect, build, fix and export models interactively. Use for hands-on modelling work on the PC; in the cloud, use headless Blender scripts (tools/blender/) instead.
---

# Blender MCP (live Blender on Kayed's PC)

**Where it runs:** only in a *local* Claude Code session on Kayed's PC with Blender open. A cloud
session has no Blender UI and no MCP connection — there, write a script in `tools/blender/` and run
`blender -b --factory-startup -P tools/blender/<script>.py -- <out.glb>` (see docs/TOOLING.md §1).

**Setup:** docs/TOOLING.md §2.2 (install, enable the "MCP for Blender" add-on, N panel → Start MCP
Server, `claude mcp add blender uvx mcp-for-blender`). Test: "use blender to add a cube and list the
scene objects". If tools are missing: Stop/Start the server in Blender, then restart Claude Code.

## How we use it
1. **Inspect before changing:** list scene objects, poly counts, materials, modifiers.
2. **Small reversible steps.** Ask Kayed to save (Ctrl+S) before big operations; MCP actions are not
   always undoable with Ctrl+Z.
3. **Keep the art rules** (docs/ART_STYLE.md, docs/art/CHARACTER_DESIGN.md): low poly, characters
   ~3–5k tris, palette-strip UVs for environments (`assets/textures/palettes/*.png`), hand-painted
   128–256 px textures for characters, no baked lighting (the toon shader lights everything).
4. **Anything worth keeping becomes a script.** Turn the final steps into `tools/blender/<name>.py`
   so the cloud can rebuild it headless. The .blend is not the source of truth.
5. **Export:** glTF 2.0 binary (.glb), +Y up, apply modifiers, into `assets/models/...`; then the
   gate imports it (`bash tools/check.sh`).
6. Cleanup tools in the pipeline: `qremeshify` (quads), Decimate (budget), `garmentcode` (clothes).

Never import or recreate models from existing games (see `cultural-care` → Reference material).
