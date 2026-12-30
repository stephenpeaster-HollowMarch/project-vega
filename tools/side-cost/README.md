# Side camera pickup cost

Run from 892c51f with the integrated coin and belt bounds fixes, Godot
4.7.2 Web templates, Chromium, Node with Playwright, GNU sed and Python 3.
Use a disposable export with full assets. Never deploy the diagnostic.

```bash
set -eu
mkdir -p build
d=$(bash tools/bridge3d/prepare.sh)
godot --headless --path "$d" --import
bash tools/bridge3d/compress.sh "$d"
godot --headless --path "$d" --import
t=tools/side-cost
bash "$t/stage.sh" "$d"
export CHROMIUM=/usr/bin/chromium CPU_RATE=4
for i in 1 2; do
  node "$t/run.cjs" "$d/build/web" >"build/side$i.log"
done
python3 "$t/report.py" build/side{1,2}.log
```

The isolated Wave 2 test keeps both belts loaded with ten items each,
alternating cages and gems. It uses the actual camera and conveyor code.
Each camera gets eight measured times after warmup. Compare a blank
control, beams alone, bodies alone, projected shadows alone, stock and
a guarded shadow lookup. Each pickup normally combines two quads in
one instanced mesh, with the lid light in another instanced mesh.
The layer controls split the pickup mesh at its UV2 flag for attribution
only. Their timings include synchronization and viewport readback and
cannot be added to predict a full frame. All timings use 270×480
Chromium SwiftShader with 4× CPU throttling.

The candidate skips only the explicit-LOD alpha sample when its result
would be overwritten with zero outside the local image. The wider
contact shadow still runs. The report compares the complete rendered
frame hash with stock at every measured time.

Median paired milliseconds from two launches, first / second. The first
four columns subtract blank. Saved time subtracts guarded from stock.

| Camera | Light | Body | Shadow | Stock | Saved |
| --- | ---: | ---: | ---: | ---: | ---: |
| Left | 1.45 / 3.65 | 13.30 / 18.70 | 1.55 / 2.65 | 23.55 / 26.20 | 3.85 / 3.75 |
| Center | −0.80 / 0.55 | 3.05 / 2.15 | −1.00 / 0.40 | 1.40 / 2.95 | −0.45 / 0.10 |
| Right | 3.60 / 3.65 | 19.35 / 18.50 | 3.35 / 3.45 | 27.25 / 26.95 | −2.15 / 5.75 |

Each layer contributed visible pixels in every sample. The pickup bodies
dominate the side cost at unchanged instance counts. No whole layer can
be dropped. The guard matched all 48 stock hashes but right-side timing
reversed across launches. Small negative deltas illustrate timing noise.
Keep the stock shader. Profile body texture and lighting work before
considering finer culling. These results exclude targeting outlines and
other combat layers and do not measure a physical device.
