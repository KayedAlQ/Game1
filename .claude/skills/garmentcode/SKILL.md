---
name: garmentcode
description: Generate parametric sewing patterns (2D panels + stitches) with GarmentCode / pygarment as the base for character clothing — kandura, abaya, shayla, sirwal, vests — then bring them into Blender. Use when designing or resizing a character's garments.
---

# GarmentCode (parametric sewing patterns)

GarmentCode (MIT, Korosteleva & Sorkine-Hornung, SIGGRAPH Asia 2023) writes sewing patterns as
Python programs: panels, edges and stitches, parameterised by body measurements and design params.
Repo: https://github.com/maria-korosteleva/GarmentCode · library: `pygarment` on PyPI.

## Verified setup (cloud, 2026-12-02)
`pip install pygarment` alone is not enough — the examples import modules that live in the repo.
NumPy ≥ 2.2 breaks it (2-D `np.cross`); pin **numpy 2.1.x**.
```bash
python3 -m venv "$SCRATCH/gcenv"
"$SCRATCH/gcenv/bin/pip" install "numpy==2.1.3" pygarment
git clone --depth 1 https://github.com/maria-korosteleva/GarmentCode "$SCRATCH/gc"
cd "$SCRATCH/gc"
# system.json: copy system.template.json and point "output" at ./out (others may stay as-is)
PYTHONPATH=. "$SCRATCH/gcenv/bin/python" test_garmentcode.py   # → out/<name>/*_pattern.svg/.png/.json
```
Output per garment: `*_specification.json` (panels, 2-D vertices, stitches), SVG/PNG/PDF of the
pattern, and the body measurements used.

## How it fits our pipeline
1. **Garment programs live in `tools/garments/`** (our own files, e.g. `kandura.py`, `abaya.py`,
   `sirwal.py`, `shayla.py`), built from the repo's components (`assets/garment_programs/`:
   bodice, sleeves, collars, skirts, pants). The bundled set is Western (tee, skirts, pants) — Gulf
   garments must be written by us. Follow `cultural-care`: authentic cuts, no costume clichés.
2. **Body measurements per character** from docs/art/CHARACTER_DESIGN.md heights (Humaid, Maitha
   171 cm, Obaid 5'11", Kayed 6'1", George 6'0"…) as YAML next to the program.
3. **3-D:** GarmentCode's own draping uses a fork of NVIDIA Warp (GPU). Not verified on the GTX 980 —
   default instead to **Blender**: import panels from the specification JSON, sew with Blender cloth
   (sewing springs) on the character's low-poly body, apply, then `qremeshify` and Decimate to the
   ~3–5k-tri character budget. Final shapes stay low poly and toon-shaded; folds are painted, not modelled.
4. Generated patterns, venvs and clones stay out of the repo (scratch). Commit only our programs,
   measurement YAMLs and the Blender script that turns a spec into a mesh.
