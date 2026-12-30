# Wave 2 pickups, sword overlay and full-crowd barricade

Requires Godot 4.7.2 with Web templates, Git LFS assets, Chromium,
Node with Playwright, Python 3 and Bash. Use a disposable stage. Each
test replaces its Web export and restores its source entry point.
Never deploy the diagnostic.

```bash
set -eu
mkdir -p build
d=$(bash tools/bridge3d/prepare.sh)
godot --headless --path "$d" --import
bash tools/bridge3d/compress.sh "$d"
godot --headless --path "$d" --import
export CHROMIUM=/usr/bin/chromium CPU_RATE=4
for test in check wall; do
  bash tools/belt-cost/stage.sh "$d" "$test"
  for i in 1 2; do
    node tools/belt-cost/run.cjs "$d/build/web" >"build/$test$i.log"
  done
done
python3 tools/belt-cost/report.py build/check{1,2}.log
python3 tools/belt-cost/wall_report.py build/wall{1,2}.log
```

The measured db9557e stage uses the same tested layers as bad73c1.
Chromium SwiftShader at 270×480 with 4× CPU slowdown is a software
regression test. Times include post-draw wait and forced readback.
Paired differences are taken before finding the median. They are not
GPU timer queries or phone frame rates.

## Conveyor and sweep

The Wave 2 fixture submits 20 intact items and 20 beams using the
production rows, projection and shaders. Some slots naturally project
outside the viewport. Rotate hidden, cage and gem order at 24 times
across three camera positions. The CPU series averages eight updates per
sample. Full-screen effects, other actors and HUD are excluded.

The blade pass uses sword_sweep.ogv paused around 1.49 seconds, a fixed
85% lunge from row 500 and full overlay strength. Alternate the edge
quad on and off for 16 pairs. This isolates the extra ten-sample shader
from decoder, main boss and crowd costs. The report requires different
hashes for all controls and stable hashes within each frozen state.

| Paired draw delta in ms | Run 1 | Run 2 |
|---|---:|---:|
| Gems minus cages, all | −0.35 | −3.35 |
| Center cages / gems minus hidden | 5.25 / 4.20 | 4.05 / 2.55 |
| Sides cages / gems minus hidden | 28.60 / 30.65 | 34.15 / 28.15 |
| Extra blade pass | 13.40 | 11.60 |

No consistent gem penalty. Camera position affected the measurements
more than switching pickup types. Keep the current crossfade.

## Barricade

The separate fixture freezes Wave 3 with 2,048 submitted raiders,
two special foes, 300 recruits (24 rendered allies), six hit points
on the wall, and 65% wall health. Six scene updates let the bridge
finish its initial prewarm. A single update would leave the wall at
0.2% scale, so reject that case and require positive glow.

Keep the nine iron meshes in every sample. Rotate four states over 16
blocks after four warmups. The two toggles separately control all four
light panes and all six ground shadows. Each state must produce its own
stable frame hash. Paired costs subtract the same block with only the
measured layer disabled. Compare signs and repeatability before drawing
conclusions, as full-scene software rendering is noisy.

| Paired median ms | Run 1 | Run 2 |
|---|---:|---:|
| Panes with shadows on | 12.85 | −0.90 |
| Shadows with panes on | −2.55 | −1.25 |
| Combined over iron only | −1.20 | 8.70 |

The combined delta was positive in 7/16 and 9/16 blocks. The complete
frames took 490 and 514 ms at the median under software rendering.
These measurements cannot reliably resolve either layer's cost. Keep
both and repeat with hardware timers before changing the renderer.
