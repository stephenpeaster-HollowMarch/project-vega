# Rank S coin draw cost

Run from the repo root with Git LFS, Godot 4.7.2 and Web templates, Chromium,
Playwright for Node, Python 3 and Bash. Use a clean working copy for the
patched pass. Only the patched pass takes coins.gd from the working tree.
All other assets and timing constants are extracted from db9557e.

```bash
set -eu
export CHROMIUM=/usr/bin/chromium CPU_RATE=4
for mode in stock patched; do
  flag=0
  if [[ $mode == patched ]]; then flag=1; fi
  d=$(PATCHED=$flag bash tools/coin-flood/stage.sh)
  node tools/coin-flood/run.cjs "$d/build/web" >"build/flood-$mode.log"
done
python3 tools/coin-flood/report.py build/flood-{stock,patched}.log
```

The fixture fills the production mesh from a fixed six-digit score, using
a fixed origin and camera. It isolates the two coin passes from the
digits, army, road and dynamic lights. Four rotations of the draw order
compare a blank frame, shadows, coins and both together. Starting at
1.35 s the combined pass runs production sync, including after the last
coin has arrived. The early 0.55 s sample sets both draws directly to
exclude the score digits. The 2.999 s sample checks the cutoff boundary
and is excluded from the active and finished timing groups.

Times include waiting for post-draw and reading back the viewport at
270×480. SwiftShader is software rendering. Chromium's 4× CPU slowdown
does not emulate a specific GPU. The shadow increment includes vertices,
rasterization, blending and scheduling noise. It cannot isolate fragment
overdraw alone. After arrival the stock shaders shrink the geometry to
zero, so the empty control comparison measures submission and geometry
work with no visible fill.

Each pass submits 820 instances of 168 vertices and 160 triangles. The
generator uses 8s+8 vertices and 8s triangles for s segments. At 12
instead of 20 segments, both passes together would drop from 275,520
to 170,560 source vertices and 262,400 to 157,440 triangles. This is a
geometry estimate only. It does not predict a 40% frame-time saving.
No lower-detail mesh is generated or used.

In one stock and one patched launch, all 128 frame hashes matched.
The 12 post-arrival combined samples had a median 407.5 ms stock and
18.85 ms patched including readback (blank 17.8 and 15.85 ms).
Active paired shadow increments were 111.75 and 101.5 ms respectively.
Active combined medians varied from 324.7 to 357.95 ms. The change
targets only the invisible interval after arrival. Validate in the
full game on hardware before inferring a player-facing speedup.
