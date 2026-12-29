# Cabinet transition cost

Use Godot 4.7.2 with matching Web templates, Node with Playwright, and
Chromium. Put this tools/cabinet-cost directory into each checkout to
compare, including the unmodified baseline. In each run
`python3 tools/cabinet-cost/stage.py` and save the printed directory.
The probe copies src and assets into build/, instruments callbacks, and
replaces the entry scene only in that disposable export. Do not ship it.

With BASE and NEW set to those absolute directories, run sequentially:

```bash
export CHROMIUM=/usr/bin/chromium
CPU_RATE=1 node tools/cabinet-cost/run.cjs "$BASE/build/web" 1.5 > build/old-1.log
CPU_RATE=1 node tools/cabinet-cost/run.cjs "$NEW/build/web" 1.5 > build/new-1.log
python3 tools/cabinet-cost/report.py build/{old,new}-1.log
CPU_RATE=4 node tools/cabinet-cost/run.cjs "$NEW/build/web" 1 > build/new-4.log
CPU_RATE=4 node tools/cabinet-cost/run.cjs "$BASE/build/web" 1 > build/old-4.log
python3 tools/cabinet-cost/report.py build/{old,new}-4.log
```

Each process starts a fresh local browser. Two visits each advance the real
arcade controller for 90 fixed 1/30 s steps with audio stubbed. The probe
taps the coin and hero, changes difficulty, starts the dive, reopens the
menu and jumps to and from the idle score table. It hashes both the flat
monitor texture and the composed viewport after 27 draws per visit.
The two visits compare across builds at matching steps.

CPU rows contain visit, frame, elapsed through frame_post_draw, redraw,
paint_glass, paint_labels (zero on baseline), paint_front and draw_cabinet.
Times are microseconds. The report adds redraw and both monitor callbacks,
including cache invalidation and rebuilding. The front already includes
the cabinet. Screen readback follows the timer but can disturb subsequent
frames. Through-draw time includes scheduling and excludes GPU completion.
Desktop SwiftShader and CPU slowdown cannot establish phone FPS.

## Results against 272d583

One launch per build at each setting, with reversed order on the second
setting. Median redraw plus monitor callback times in milliseconds:

| backing and CPU | title | coin | selection | start |
|---|---:|---:|---:|---:|
| 405×720 normal | 0.20 → 0.10 | 0.20 → 0.10 | 0.35 → 0.20 | 0.30 → 0.20 |
| 270×480 4× slowdown | 0.95 → 0.15 | 0.85 → 0.25 | 2.30 → 1.20 | 2.00 → 1.25 |

All 108 sampled pairs matched on both surfaces. Overall timings varied,
including slower through-draw title time at 4× (11.75 → 13.40 ms).
The measured improvement is in CPU command rebuilding. The GPU still
draws the same layers and effects. Readback and other host work (including
export during part of the normal baseline) limit timing precision.

## Cabinet light comparison

To compare the original and optimized light calculation in one export, use
a checkout containing this probe and the candidate shader. Keep the
baseline shader in a disposable location outside the game sources.

```bash
mkdir -p build
git show 272d583:src/cabinet.gdshader >build/before.gdshader
stage=$(python3 tools/cabinet-cost/stage.py --lighting build/before.gdshader)
export CHROMIUM=/usr/bin/chromium CPU_RATE=1
for scale in 1.5 1; do
  node tools/cabinet-cost/run.cjs "$stage/build/web" "$scale" >"build/light-$scale.log"
done
python3 tools/cabinet-cost/lighting_report.py build/light-{1.5,1}.log
```

The fixture freezes six cabinet states and alternates the two shaders in
ABBA order. Each block warms for three frames, drains the previous render
by reading back its image, then times four redraws including the full image
readback. Each measured frame must match the first frame of its state byte
for byte. The order reduces linear drift but cannot remove scheduling or
readback noise. The timer measures more than shader execution. This is a
regression check on software Chromium, not a prediction of device FPS.

Repeat with `--reverse` added to the staging command and save separate
logs to test BAAB order. Use the same report script for both orders.
The two shader paths differ only in whether the 16-sample reflected light
loop runs when the sampled cabinet is fully transparent, the power is zero
or the final reflected-light weight is zero. Partially transparent edges
with nonzero lighting still take all 16 samples.

### Results on 6ba3116 with the lighting branch

Both orders matched the original bytes in all six poses at both sizes.
The moving cabinet probe also matched 54 pairs of tube and screen hashes
at 405 × 720. Median redraw plus readback in ms, pooling individual
samples across both orders (16 per shader per pose, 96 per shader per size):

| backing | all poses | Vega selection | Nyx selection | unlit pullback |
|---|---:|---:|---:|---:|
| 270 × 480 | 94.10 → 82.75 | 117.85 → 128.10 | 102.95 → 98.70 | 91.00 → 69.65 |
| 405 × 720 | 102.80 → 92.25 | 103.30 → 104.90 | 98.55 → 91.25 | 94.90 → 58.30 |

Vega selection was slower in ABBA and faster in BAAB at both resolutions.
Retest this case on a physical phone before drawing conclusions about GPU
performance. The total also weights all six poses equally regardless of
how long players spend on each one.
