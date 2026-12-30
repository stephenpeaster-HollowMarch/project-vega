# Conveyor and level-start texture costs

Run from the repository root with Godot 4.7.2 Web templates and Playwright.
The checkout needs the c0fc58d Git object. Only the disposable build directory
receives extracted textures and temporary quarters.

```bash
mkdir -p build
CHROMIUM=/usr/bin/chromium bash tools/sheet-upload/turns.sh
# Substitute the directory printed at startup.
python3 tools/sheet-upload/turns.py build/turns.XXXXXX/build/results.jsonl
```

The original and four quarters use the default lossless import path, as in
the [fire probe](README.md). This is a baseline for that path only. The
optional compress.sh Basis pipeline requires its own measurements.
Applying Godot's transparent edge repair separately on cut tiles changed
imported texels. The fixture instead runs that step once before cutting,
disables duplicate repair on each tile and checks every imported base-level
byte against the original before export. This checks texture data only.
The cut at y=1920 crosses a 256-pixel frame in goods.gdshader. Linear
filtering across seams and sampling lower levels could also differ.
Keep the existing atlas and shader.

Four fresh Chromium pages in one process use SwiftShader at 270×480 with
4× CPU throttling. Each group goes before and after its counterpart twice.
The PCK is already mounted. Each texture stays loaded and has one WebGL
submission. Cold load includes submission. First draw includes cold load
and ends at Godot's frame_post_draw, before a separate one-pixel readback.
The readback includes synchronization. Neither measures display latency.
The quarter probes yield frames between loads, so sums exclude those gaps.
These are software-renderer measurements, unsuitable for predicting phone FPS.

## Results

Medians in milliseconds except memory. Compute maxima and totals within
each page before taking medians. Each column is independent.

| Sheet | MiB | Cold | Cached | WebGL submission | First draw | Readback |
|---|---:|---:|---:|---:|---:|---:|
| turns | 80.00 | 5118.7 | 0.95 | 1056.0 | 5626.9 | 28.6 |
| Largest quarter | 20.00 | 1396.8 | 3.55 | 196.8 | 1522.0 | 16.3 |
| Four quarters combined | 80.00 | 3875.9 | 4.30 | 264.4 | 4282.1 | 47.9 |
| vega_start | 7.31 | 221.4 | 0.00 | 4.3 | 266.3 | 5.8 |
| nyx_start | 7.37 | 226.5 | 0.25 | 17.0 | 304.1 | 9.0 |

The longest quarter cold load on each page took 806, 2726, 1587 and
1206 ms versus 4927, 5310, 5667 and 4342 ms for the original. Even the
shortest of these stalls is too long during play. Keep first use behind
loading and retain the cached reference. The existing bridge preloads
turns. Splitting all four saves essentially no texture memory. A hypothetical
single 2048×1920 sheet would cost about 20 MiB at the same accounting rate.
That estimate implies fewer pixels and gives no timing or quality guarantee.
