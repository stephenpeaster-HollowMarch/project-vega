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
