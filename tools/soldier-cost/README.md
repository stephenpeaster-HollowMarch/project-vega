# Soldier batch costs

From the repository root with c0fc58d available, Godot 4.7.2 and its Web
templates, Chromium and Playwright, run the following. Replace the example
directory with the first line printed by the build.

```bash
export CHROMIUM=/usr/bin/chromium
bash tools/soldier-cost/build.sh
d=build/soldiers.XXXXXX/build
node tools/sheet-upload/run.cjs "$d/web" soldiers >"$d/repeat.jsonl"
python3 tools/soldier-cost/results.py "$d/"*.jsonl
```

The disposable Web project extracts the original soldier mesh functions,
crowd shader and friendly textures. It uses a fixed orthographic grid of
60 animated instances as a stress case. The source revision normally shows
up to 24 allies. No simulation, formation sorting or combat is timed.
All cases update 960 floats per frame. Each instance includes the body and
its shadow. The validator requires 60 instances and 240 primitives per frame.

One batch gives the lower bound for draw count. For two additional kinds
the batches contain 40, 10 and 10 instances. For three they contain 40, 7,
7 and 6. Positive modes reuse one sheet across materials. Negative modes
bind independent mipmapped copies of the same 2304×768 RGBA8 source.
No special art or new shader logic is involved. This isolates the texture
binding and draw structure. It cannot measure the cost of future shader
branches, per-kind artwork or changing transparency order.

Each page allocates all four textures up front and measures the incremental
Godot texture memory after each allocation. Sampled MiB below counts only
the sheets referenced by each mode, excluding the common cheer texture and
source asset. A larger packed atlas would still pay for its extra texels.
Sharing a texture across different materials does not merge their draws.

Four Chromium pages in two forward/reverse pairs, SwiftShader, 270×480,
DevTools CPU throttle 4×. Discard ten frames per mode per page. Pool the
remaining 120 frames per mode. CPU covers packing and assigning buffers.
Gap is the interval between Godot frame_post_draw callbacks, including
browser scheduling. P95 uses nearest rank. Times are milliseconds.

| Mode | Draws | Sampled MiB | CPU median | Gap median | Gap p95 |
|---|---:|---:|---:|---:|---:|
| One batch | 1 | 9 | 0.10 | 25.60 | 57.1 |
| Two extra, shared | 3 | 9 | 0.15 | 31.60 | 70.3 |
| Three extra, shared | 4 | 9 | 0.65 | 29.45 | 64.8 |
| Two extra, separate | 3 | 27 | 0.50 | 26.45 | 72.6 |
| Three extra, separate | 4 | 36 | 0.35 | 25.20 | 46.5 |

Retain one batch wherever the same material and sheet suffice. It preserves
the current far-to-near order and minimizes draws. Each extra full sheet
added 9,437,176 bytes. Timing ranks reversed between pages. For example,
four separate sheets had page medians from 20.3 to 41.3 ms. These results
support draw and memory budgets only. They do not establish a speed win
or predict performance on a phone.
