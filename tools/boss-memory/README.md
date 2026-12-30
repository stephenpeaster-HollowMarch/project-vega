# Later boss memory stress test

Use a disposable compressed stage. This replaces its Web export with
a local diagnostic and restores its entry point. From repository root
with Godot 4.7.2, Web templates, Node with Playwright, Chromium, Linux
procfs and Python 3 installed, run

```bash
set -eu
mkdir -p build
d=$(bash tools/bridge3d/prepare.sh)
godot --headless --path "$d" --import
bash tools/bridge3d/compress.sh "$d"
godot --headless --path "$d" --import
CHROMIUM=/usr/bin/chromium bash tools/boss-memory/run.sh "$d"
```

Four independent 270×480 Chromium SwiftShader launches at native CPU
speed use the existing army-load RSS sampler. Its split flag selects the
Queen, batch selects the Thresher. Only the choice of boss changes.
Both have a 300 recruit squad with 24 rendered allies. Each runs 24
synthetic simulation samples 40 ms apart with lightning and four
staggered siege bursts. Check the Queen's dive or the Thresher's drum,
visible squad count, light and effect activity. This covers a fixed
attack window, not the whole encounter or a worst-case upper bound.

RSS sampling starts before bridge construction after script preload.
It includes scene loading, rendering and other Chromium renderer memory,
sampled nominally every 5 ms. It excludes the GPU process and can miss
transient peaks. Godot texture and buffer counters are sampled after each
rendered frame. They can overlap process memory and each other in time.
Do not add the three columns or extrapolate them to phone hardware.

## Results on 7fefb70

All four runs reached two lights and four siege instances. Godot texture
memory rose from 78.42 to 173.91 MiB and buffers from 8.15 to 19.78 MiB.
The sampled peaks matched the last frame to two decimals for both bosses.

| Boss | Renderer initial MiB | Sampled peak MiB | Final MiB |
|---|---:|---:|---:|
| Queen A | 617.22 | 641.43 | 551.95 |
| Thresher A | 650.90 | 658.59 | 552.19 |
| Thresher B | 629.06 | 640.52 | 553.16 |
| Queen B | 688.81 | 688.81 | 548.74 |

The largest RSS sample was already present at the start of Queen B.
These samples cannot attribute a peak to either attack. Investigate
shared scene startup and texture residency before boss-specific changes.
