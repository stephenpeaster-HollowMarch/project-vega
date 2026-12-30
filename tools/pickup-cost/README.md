# Full-screen pickup mask cost

Use a disposable compressed bridge prepared from bad73c1 (the measured
db9557e stage has identical effect shaders, bridge and pickup sheets).
The export replaces the disposable Web build. Do not deploy it.
Requires Godot 4.7.2 with Web templates, Chromium, Node with Playwright,
Python 3, Git LFS assets and Bash.

```bash
set -eu
mkdir -p build
d=$(bash tools/bridge3d/prepare.sh)
godot --headless --path "$d" --import
bash tools/bridge3d/compress.sh "$d"
godot --headless --path "$d" --import
bash tools/pickup-cost/bounds.sh "$d"
bash tools/pickup-cost/stage.sh "$d"
export CHROMIUM=/usr/bin/chromium CPU_RATE=4
for i in 1 2; do
  node tools/pickup-cost/run.cjs "$d/build/web" >"build/mask$i.log"
done
python3 tools/pickup-cost/report.py build/mask{1,2}.log
```

The mask maps a screen point into a parallelogram. Its four corners are
the origin plus either, both or neither of the projected basis vectors.
Summing their negative and positive components gives the axis limits.
Expand each belt's union by two layout pixels for rounding. Even partially
submerged pickups contribute the full parallelogram. Only points outside
both unions bypass the original function. The headless test checks the
empty sentinel and 40,000 corners including reversed axes.

Two Chromium SwiftShader launches at 270×480 and 4× CPU slowdown compare
the original shaders with zero active masks, the original with pickups,
and the optimized version with pickups. Rotate order after two warmups.
Use a constant backdrop and synthetic projected pickups spanning both
belts, one empty belt, clipped and overlapping shapes, tilt and animated
atlas frames. Every active frame differed from the zero-count control
and matched its optimized counterpart (64 pairs).

Median paired differences in milliseconds, first / second launch

| Effect | Pickups | Original minus zero | Original minus optimized |
|---|---:|---:|---:|
| Overdrive | 8 | 21.55 / 20.55 | 19.65 / 15.15 |
| Overdrive | 20 | 46.90 / 44.75 | 23.60 / 31.35 |
| Black Hole | 8 | 13.50 / 18.15 | 14.35 / 12.10 |
| Black Hole | 20 | 43.05 / 42.85 | 23.85 / 23.20 |

Each launch samples four 8-item layouts and twelve 20-item layouts per
effect. These timings include waiting for post-draw and forced viewport
readback, exclude CPU bounds construction, and isolate the effect from
combat. Broad overlapping belt bounds can reduce the benefit. Verify
full-game camera sweeps and actual device timing separately.
