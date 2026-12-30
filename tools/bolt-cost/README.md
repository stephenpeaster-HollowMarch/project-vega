# Lightning submission benchmark

Use a disposable compressed Web stage. This **replaces its export** with
a local benchmark. The source entry point is restored on exit. Never deploy
this build. From the repository root with Godot 4.7.2, Web templates, GNU
sed, Node with Playwright, Chromium and Python 3 installed, run

```bash
set -eu
mkdir -p build
d=$(bash tools/bridge3d/prepare.sh)
godot --headless --path "$d" --import
bash tools/bridge3d/compress.sh "$d"
godot --headless --path "$d" --import
bash tools/bolt-cost/stage.sh "$d"
for n in 1 2; do
  CHROMIUM=/usr/bin/chromium CPU_RATE=4 node tools/airborne-cost/run.cjs "$d/build/web" >"build/bolt$n.log"
done
python3 tools/bolt-cost/analyze.py build/bolt{1,2}.log
```

The Wave 3 state from e16190f freezes the simulation at 8 seconds with
2,048 enemies, 24 drawn allies, two elites, 20 goods and the obstacle.
The strike is 60 ms old with ten hits. The stock path sends 75 AA
polylines. A disposable copy of the same weapon script preserves the
seed, path generation, forks and colors. It triangulates the strokes
in GDScript using the open-path feather, miter and cap conventions of
[Godot 4.7.2](https://github.com/godotengine/godot/blob/4.7.2-stable/servers/rendering/renderer_canvas_cull.cpp).
Single defers all strokes until after the glows. Grouped flushes before
each intervening glow to preserve blend order. Counts are triangle array
submissions for strokes only, excluding glow commands.

Three warmup blocks precede 18 measured blocks with rotating and reversed
order. Each row records scene sync, weapon command generation including
any final flush, elapsed through forced image readback (all in µs), and
batch submissions. The two flags compare full RGBA buffers with stock
within that block. Whole-scene animation can confound sequential pixel
comparisons. A mismatch alone cannot identify the responsible pixels.

## Results on 7fefb70

Two Chromium SwiftShader launches at 270×480 and 4× CPU throttling,
108 measured frames. Times in ms, launch A / B. MAD is the median
absolute deviation of the paired elapsed differences.

| Path | Identical to stock | Median command time | Paired command delta | Paired elapsed delta | Elapsed MAD |
|---|---:|---:|---:|---:|---:|
| Stock | reference | 10.10 / 11.00 | — | — | — |
| Single | 0/36 | 12.70 / 12.40 | +2.05 / +1.70 | −7.95 / −19.55 | 23.95 / 20.80 |
| Grouped | 36/36 | 14.90 / 15.00 | +5.00 / +3.80 | −20.60 / −12.00 | 26.85 / 33.10 |

The earlier e16190f test measured 8.70 / 9.80 ms for stock on bbff13c.
Use the contemporaneous stock control for decisions. Reject the single
batch on pixel differences. Grouped matched this frozen frame, but its
CPU cost increased and the elapsed savings were smaller than the MAD.
Keep stock. Any future grouped implementation needs multiple strike
seeds, ages, boss states and hardware GPU measurements before adoption.
These readback timings do not predict phone FPS.
