# Conveyor decode overlap experiment

Local Godot 4.7.2 Web benchmark. Use a disposable stage only.
Requires Node, Playwright and a Chromium build with WebCodecs ImageDecoder.

```bash
set -eu
d=$(bash tools/bridge3d/prepare.sh)
cp tools/turns-cost/probe.gd "$d/src/"
sed 's@src/main.gd@src/probe.gd@' src/main.tscn >"$d/src/main.tscn"
godot --headless --path "$d" --import >"$d/import.log" 2>&1
godot --headless --path "$d" --export-release Web >"$d/export.log" 2>&1
export CHROMIUM=/usr/bin/chromium
for mode in validate baseline worker worker baseline; do
  node tools/turns-cost/run.cjs "$d/build/web" "$mode"
done
```

The loopback server instruments the generated JS preload callback in memory.
It locates the exact imported texture inside the pack beforehand, so production
would need an export-time offset manifest. Both modes preload the main script
and construct a child game under the same probe. The trial transfers only the
compressed slice to a worker, waits at scene entry for decoded pixels, then
seeds the resource cache. Each timed run verifies the shader binding.
Validation separately compares every byte before upload against Godot WebP
decode. The fixture deliberately fails on an unsupported decoder or pack layout.
No game files or loader changes ship with this experiment.

Times in ms since navigation, except wait, copy and texture creation which
are elapsed durations. Draw is Godot's first post-draw signal after adding
the game. It does not measure when the browser presents the frame.

## Trial on 1385c53

Fresh Chromium processes, SwiftShader, 270×480, DPR 1, normal CPU,
local delivery. All 62,914,560 RGBA bytes matched. All four bindings passed.

| Mode | Pack | Entry | Wait | Copy | Texture | Loaded | Draw |
|---|---:|---:|---:|---:|---:|---:|---:|
| baseline |1399|3836|–|–|–|7074|12202|
| worker |1274|3410|658|21|47|6964|10607|
| worker |1381|3704|553|23|118|6893|11068|
| baseline |1019|3134|–|–|–|6793|11898|

Entry through game initialization changed by +316 and −470 ms in adjacent
pairs. Worker callbacks arrived at 4060 and 4252 ms, after scene entry.
Draw arrived earlier in both trials, but yielding before game construction
also lets the renderer initialize early. A matched yield-only control is
needed to attribute that difference. Hold integration. The 60 MiB worker
buffer overlaps its WASM copy, and peak device memory remains unmeasured.
No physical phone results or final framebuffer parity claims.
