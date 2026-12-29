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

## Frame-matched control

After validation on the same export, use Bash with pipefail to keep failed
launches out of the comparison. This control yields the same number of Godot
process frames as the corresponding worker before starting ordinary synchronous
construction. It never starts the decoder worker. Matching frame counts cannot
guarantee identical wall time, so inspect the entry-to-construction interval too.

```bash
set -eo pipefail
run_probe() {
  node tools/turns-cost/run.cjs "$d/build/web" "$1" "${3:-0}" | tee "$d/$1$2.log"
}
for n in 1 2; do
  if [[ $n == 2 ]]; then run_probe baseline "$n"; fi
  run_probe worker "$n"
  count=$(sed -n 's/.* frames=\([0-9]*\) .*/\1/p' "$d/worker$n.log")
  test -n "$count"
  run_probe control "$n" "$count"
  if [[ $n == 1 ]]; then run_probe baseline "$n"; fi
  python3 tools/turns-cost/compare.py "$d"/{worker,control,baseline}"$n.log"
done
```

Construction starts immediately before Game.new(). In worker trials the
JS-to-WASM copy and texture creation are charged to entry-to-construction.
Entry-to-loaded includes both the wait and construction. Pack-to-draw includes
engine initialization after pack delivery. Worker runs precede their matched
controls, so the comparison can still include order effects.

### Matched results on c935c8e with this probe

Same Chromium settings as above. The independent byte comparison and all
six shader binding checks passed. Values are elapsed ms from scene entry.

| Pair | Mode | Frames | Construct | Loaded | Draw |
|---|---|---:|---:|---:|---:|
| 1 | worker | 48 | 884 | 3367 | 7752 |
| 1 | control | 48 | 802 | 4413 | 9429 |
| 1 | baseline | 0 | 1 | 3871 | 11004 |
| 2 | baseline | 0 | 4 | 4000 | 10484 |
| 2 | worker | 39 | 750 | 4257 | 8731 |
| 2 | control | 39 | 672 | 4884 | 10410 |

With equal yields, the worker reached post-draw 1677 and 1679 ms sooner.
Against ordinary startup, initialization finished 504 ms sooner in one
trial and 257 ms later in the other. Both worker trials reached post-draw
earlier, but this small software-rendered sample cannot establish a phone
benefit. Keep the production loader unchanged. Next test whether starting
as soon as the compressed slice arrives can avoid the late worker callback
without a duplicate download or a second full pack buffer.
