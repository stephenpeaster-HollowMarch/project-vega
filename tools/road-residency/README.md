# Wave texture residency and road geometry

Run from repo root with LFS assets available, Godot 4.7.2 and Web templates,
Chromium, Node with Playwright, Python 3 and Bash. The disposable Web
export contains a diagnostic entry point. Never deploy it.

```bash
set -eu
mkdir -p build
d=$(bash tools/bridge3d/prepare.sh)
godot --headless --path "$d" --import
bash tools/bridge3d/compress.sh "$d"
godot --headless --path "$d" --import
bash tools/road-residency/stage.sh "$d"
export CHROMIUM=/usr/bin/chromium
for wave in 0 1 2; do
  CPU_RATE=1 WAVE=$wave node tools/road-residency/run.cjs "$d/build/web" >"build/road-$wave.log"
done
for run in 3 repeat; do
  CPU_RATE=4 WAVE=3 node tools/road-residency/run.cjs "$d/build/web" >"build/road-$run.log"
done
python3 tools/road-residency/report.py build
```

Each wave starts in a fresh Chromium SwiftShader context at 270×480.
The game script is preloaded, then the production bridge is added.
A synthetic 24-frame boss attack uses Vega, 300 recruits, 24 visible
allies, lightning and four siege bursts. Sample Godot texture and buffer
counters after each draw. The scan inspects only already cached stage
PNG/JPG resources and prints width, height and Godot Image.Format value.
The counters also include other resources such as render targets.
They are neither whole-process memory nor physical phone measurements.

The separate 4× CPU runs time synchronous load calls on uncached resources
in an already downloaded pack, keeping references until the end. Memory
deltas are taken three frames later. They exclude network and do not time
first draw or shader compilation. Geometry uses base mesh index counts,
before visibility, LOD, additional passes and partial drum gaps.

## db9557e measurements

All three runs started at 77.41 MiB textures and 8.15 MiB buffers.
Bridge creation brought these to 165.34 and 22.53 MiB. Every wave
peaked at 185.62 and 22.59 MiB, respectively. A prior later-boss test
on 7fefb70 reached 173.91 and 19.78 MiB. Many assets and the test
fixture changed between revisions. The entire difference cannot be
attributed to the new models.

The same 39 stage textures were cached after constructing the bridge.
Only vega_play and vega_scene joined them during these attacks. The
report prints the full intersection, including generated model maps.
Logical use differs from residency. Check these candidate groups first.

| First expected use | Stage resources | Texture MiB |
|---|---|---:|
| Wave 2 | march2, hive | 3.17 |
| Waves 2 and 3 | troops | 2.67 |
| Wave 3 | march3, yard | 3.17 |
| Wave 3 roller | drum_skin, drum_cap | 2.08 |
| Wave 3 train | train_loco, train_wagon | 2.67 |
| Purchase-dependent | wall_pylon, wall_box, wall_glass | 2.00 |

Keep shared
combat resources (goods, allies, siege, puffs, turns, join, island and
commander pages) ready. The barricade depends on purchase and can recur.
A developer shortcut or direct start may need any wave immediately.
Keep currently used sheets alive across swaps and retries.

### Geometry planning

| Assembly | Base triangles per complete assembly |
|---|---:|
| Train | 23,912 locomotive + 8,992 wagon = 32,904 |
| Barricade iron | 5 × 7,000 pylons + 4 × 5,000 boxes = 55,000 |
| Full roller capacity | 16,120 drum + 2,816 ends = 18,936 |

These counts exclude glass, shadow planes and effects. A full roller
uses fewer slices at a gap. For regression checks across Waves 1–3,
budget at most 55k for barricade iron wherever available, 87,904 with
the Wave 3 train or 73,936 with the roller. If all overlap, check
106,840. These are envelopes for these assets only, not total road
costs or hardware limits. Hold the sampled scene at 186 MiB textures
and 23 MiB buffers under this fixture pending device measurements.

### Hitch risk

The roller, train and wall account for 6.75 MiB of texture allocations
in the cold tests, excluding geometry buffers. Together the later-wave
groups could defer up to 13.75 MiB during Wave 1, including 7.92 MiB
specific to Wave 3. This is an opportunity estimate from individual
allocations. No runtime savings have been demonstrated.

On the two 4× runs the train pair took 274/298 ms combined, roller
textures 162/180 ms, wall resources 173/233 ms and even the small
march sheets 31–49 ms each. Hive, yard and troops individually took
150–185 ms. No tested asset consistently fits a 16.7 ms frame.
Retain preloads for now. Test preparing Wave 3 assets behind an existing
transition before changing residency. Measure input responsiveness, a
direct Wave 3 start, replay and retry before adopting that change.
