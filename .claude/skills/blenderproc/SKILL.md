---
name: blenderproc
description: Batch-render scripted Blender scenes headless with BlenderProc — turntables and contact sheets of our .glb models for review, plus depth/normal/segmentation passes. Use when you need many consistent renders of assets without the game running.
---

# BlenderProc (procedural headless rendering)

BlenderProc (DLR, GPL-3, https://github.com/DLR-RM/BlenderProc) runs a Python script inside its own
Blender to build scenes and render colour + depth/normals/segmentation, written to HDF5.

## Verified setup (cloud, 2026-12-02)
- It **downloads and uses its own Blender 4.2.1** (not our 5.3) on first run (~400 MB).
- On Python 3.13 the `progressbar` dependency fails to build; install BlenderProc without deps and
  add the rest by hand:
```bash
python3 -m venv "$SCRATCH/bpenv"
"$SCRATCH/bpenv/bin/pip" install --no-deps blenderproc
"$SCRATCH/bpenv/bin/pip" install requests pyyaml matplotlib Pillow h5py progressbar2 numpy setuptools
cd "$SCRATCH/bpwork" && "$SCRATCH/bpenv/bin/blenderproc" quickstart --blender-install-path "$SCRATCH/bpblender"
# → output/0.hdf5   (quickstart rendered in ~5 s on CPU)
"$SCRATCH/bpenv/bin/blenderproc" vis hdf5 output/0.hdf5   # inspect
```
Scripts are run with `blenderproc run <script.py>`, never plain `python`.

## How we use it
- **Asset review sheets:** load each `assets/models/**/*.glb`, render N turntable angles with flat
  lighting at fixed camera distance, write PNGs, then tile them with `opencv` into one contact sheet
  per milestone for Kayed/Codex.
- **Silhouette/readability checks:** render segmentation masks of characters at gameplay distance
  and measure silhouette area/overlap with `opencv`.
- It is **not** our game renderer: final look = Godot toon shader. Judge shape, scale and
  silhouette here, colour and shading in Godot (`godot-screenshot`).
- Keep the venv, Blender download and renders in scratch; commit only scripts in `tools/render/`.
