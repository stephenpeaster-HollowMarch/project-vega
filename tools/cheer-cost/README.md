# 256-soldier animation stress test

From the repository root with Godot 4.7.2, Web templates, GNU sed, Node
with Playwright, Chromium and Python 3, run

```bash
set -eu
d=$(bash tools/cheer-cost/stage.sh)
for n in 1 2; do
  CHROMIUM=/usr/bin/chromium CPU_RATE=4 node tools/airborne-cost/run.cjs "$d/build/web" >"build/cheer$n.log"
done
python3 tools/cheer-cost/analyze.py build/cheer{1,2}.log
```

The disposable project extracts the soldier mesh, material setup, shader
and sheets from 13d3df0. It uses the production Basis import settings for
the cheer sheet. Both animations are resident throughout. One MultiMesh
holds 256 soldiers in a fixed orthographic grid with shadows. Production
limits displayed allies to 24. This test isolates the friendly shader path
and excludes hero, enemies, gameplay, scene lighting and initial upload.

Each pair changes only the glee uniform. Both halves upload identical
instance data. Eight warmup pairs precede 64 timed pairs per launch,
alternating first mode. Fail on identical paired frames or fewer than eight
distinct frames per animation. Times include CPU updates, waiting for the
next frame and synchronous readback. No hardware GPU or phone FPS inference.

## Chromium SwiftShader, 270×480, 4× CPU throttling

All 128 measured pairs differed in pixels. Milliseconds per frame.

| Launch | Run median / p95 | Cheer median / p95 | Paired cheer minus run median | Paired MAD |
|---|---:|---:|---:|---:|
| A | 30.10 / 44.84 | 31.15 / 45.03 | +0.35 | 2.95 |
| B | 31.20 / 43.71 | 31.60 / 51.55 | +1.05 | 3.45 |

The small median increase was below paired variability in both launches.
The second launch's larger tail warrants a hardware check if stalls are
reported. Keep the existing animation and shader.
