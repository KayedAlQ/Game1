---
name: opencv
description: Image analysis and processing with OpenCV for the art pipeline and visual checks — extract palettes from concept art, snap textures to a palette strip, diff/measure screenshots, tile contact sheets, clean hand-painted textures. Use whenever an image needs measuring or batch processing.
---

# OpenCV (images: measure and process)

**Install (cloud, verified 2026-12-02):** `pip install opencv-python-headless` (cv2 5.1). On Kayed's
PC: `py -m pip install opencv-python`. Scripts that ship with the repo go in `tools/images/`;
one-off analysis stays in scratch. Godot-side render checks remain `tools/image_compare.gd` (in the
gate); OpenCV is for everything outside the gate.

## Recipes
**Dominant colours** (concept art → candidate palette, or "is this screenshot too washed out?"):
```python
import cv2, numpy as np
img = cv2.imread(path)                                   # BGR!
Z = img.reshape(-1, 3).astype(np.float32)
crit = (cv2.TERM_CRITERIA_EPS + cv2.TERM_CRITERIA_MAX_ITER, 20, 1.0)
_, lab, cent = cv2.kmeans(Z, 6, None, crit, 3, cv2.KMEANS_PP_CENTERS)
share = np.bincount(lab.ravel()) / len(lab)              # print as #RRGGBB (reverse BGR)
```
**Snap to a palette strip** (keep textures on `assets/textures/palettes/town.png`, 12 colours):
```python
P = cv2.imread("assets/textures/palettes/town.png").reshape(-1, 3).astype(np.int32)
d = ((img.reshape(-1, 1, 3).astype(np.int32) - P[None]) ** 2).sum(-1)
snapped = P[d.argmin(1)].reshape(img.shape).astype(np.uint8)
```
(Compare in Lab space — `cv2.cvtColor(..., cv2.COLOR_BGR2LAB)` — for perceptual matching.)

**Screenshot diff** (before/after a change): `cv2.absdiff(a, b)`, then mean or the share of pixels
above a threshold; save a heat map with `cv2.applyColorMap`.
**Saturation/contrast** (withered vs restored look): convert to HSV, mean of S and V; std of V.
**Contact sheet:** resize every PNG to the same size, `np.hstack` rows, `np.vstack`, `cv2.imwrite`.
**Texture clean-up** (hand-painted 128–256 px): `cv2.resize(..., interpolation=cv2.INTER_AREA)` to
size down; `cv2.bilateralFilter` to flatten noise but keep painted edges.

Gotchas: OpenCV is **BGR**, Godot/PNG tools think RGB. `imread` returns `None` (no exception) on a
bad path — check it. Keep alpha with `cv2.IMREAD_UNCHANGED`.
