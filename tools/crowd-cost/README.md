# Wave 3 crowd cost

Use a compressed disposable Web stage at 7fefb70 with the matching source.
The diagnostic overwrites its export and restores its entry point. Keep
the export local. From repository root with Godot 4.7.2, Web templates,
Chromium, Playwright for Node and Python 3 installed, run

```bash
set -eu
mkdir -p build
d=$(bash tools/bridge3d/prepare.sh)
godot --headless --path "$d" --import
bash tools/bridge3d/compress.sh "$d"
godot --headless --path "$d" --import
bash tools/crowd-cost/stage.sh "$d"
for n in 1 2; do
  CHROMIUM=/usr/bin/chromium CPU_RATE=4 node tools/airborne-cost/run.cjs "$d/build/web" >"build/crowd330-$n.log"
done
python3 tools/crowd-cost/analyze.py build/crowd330-{1,2}.log
```

Freeze the Wave 3 scene from the weapon test at eight seconds with 2,048
enemies, 24 allies, two elites, 20 goods and an obstacle. Change only
the material of the crowd mesh. Row entries, measured in microseconds
from material assignment through forced viewport readback, are

0. Original raider sheet with the Wave 3 recolor block from bb7a52e
   inserted into the current lighting shader.
1. Original raider sheet without recoloring, to isolate shader cost.
2. Current Wave 3 sheet with the current shader.

Skip four warmup blocks and measure 24 blocks per launch, alternating
direction and rotating start positions. Require stable, distinct frame
hashes across all trials. This isolates the crowd path, including texture
sampling. Loading, AI, the elites' historical rendering and input latency
are outside this comparison. Readback timings include the entire scene
and frame scheduling. They cannot predict physical phone FPS.

## Results on 7fefb70

Two Chromium SwiftShader launches at 270×480 with 4× CPU throttling,
144 measured frames. All three state hashes repeated across both launches.
Times in ms. MAD measures the spread of paired current minus recolor times.

| Launch | Recolor median | Plain median | Current median | Paired median | MAD | Current faster |
|---|---:|---:|---:|---:|---:|---:|
| A | 319.85 | 323.15 | 317.55 | −0.90 | 24.70 | 12/24 |
| B | 367.55 | 367.65 | 379.85 | +1.60 | 22.20 | 11/24 |

The paired difference changed sign and stayed well within variability.
The plain control also failed to separate the two paths reliably.
Keep the current crowd. No evidence here justifies changing it for speed.
