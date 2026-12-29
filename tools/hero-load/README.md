# Selected commander texture benchmark

Use a fresh disposable 3D stage for each case at 8a1c72e. Leave production
unchanged. The baseline loads both Vega sheets behind the cabinet. The deploy
experiment delays her win/hop/fall page until the selected run. The press
experiment additionally loads the chosen pair after drawing the button.

After the usual 3D stage preparation and imports, with d pointing at that
stage, run from the repo root in Bash. Skip both patch commands and the
hero_sheets test for baseline. Skip just the press patch for deploy.

```sh
patch -d "$d" -p0 --fuzz=0 <tools/hero-load/deploy.patch
patch -d "$d" -p0 --fuzz=0 <tools/hero-load/press.patch
cp tools/hero-load/hero_sheets.gd "$d/tests/"
godot --headless --path "$d" -s tests/hero_sheets.gd
cp tools/hero-load/check.gd "$d/stage/"
sed -i 's|res://src/main.gd|res://stage/check.gd|' "$d/src/main.tscn"
godot --headless --path "$d" --export-release Web "$d/build/web/index.html"
for pilot in 0 1; do
  CHROMIUM=/usr/bin/chromium node tools/hero-load/run.cjs "$d/build/web" 1 "$pilot"
done
```

Playwright opens a fresh 270×480 Chromium session per pilot. The first number
is navigation to first post-draw in ms. The trace gives pilot, pickup time,
Vega scene cache status and frame rows (preceding phase, interval µs, ticks,
simulation time, recruits, enemies, quality step, physics µs, draw µs).
These are software-rendered browser measurements. Do not extrapolate phone FPS.

## Hold both variants

Both reached pickup at simulation time 1.317 s with either commander. A Nyx
start left Vega's scene uncached, avoiding an estimated 24.78 MiB at RGBA8
(2048 × 3172, no mips). This measures resource retention, not process RSS
or download savings. Repeat swaps reused scene resources. Direct deployment
still decodes synchronously on the gameplay boundary. During the press test,
the second Nyx start interval measured 533 and 472 ms versus 164 and 326 ms
in two baseline launches. Vega also hit 412 and 438 ms versus 229 and 136 ms.
The startup samples varied too much to establish a speedup. Keep the existing
loading order until decoding can be separated from input and deployment.

## Worker experiment (isolated Web export only)

Use an unmodified stage first. Run from the repo root with Playwright,
Chromium and the Godot 4.7.2 Web release template installed. Use a fresh
output directory per variant. The runner binds loopback only. It resolves
the six unique VP8L payload sizes against the exact local PCK before loading
the page. This fixture depends on Godot's internal Emscripten FS, unpacked
GST2 v1 textures, a pack named index.pck and Chromium WebCodecs. Never use
the size lookup in production.

```sh
export CHROMIUM=/usr/bin/chromium
tool=tools/hero-load
mkdir -p "$d/build"/{decode,base,warm}
cp "$tool"/{check,decode,warm}.gd "$d/stage/"
entry="$d/src/main.tscn"
sed -i 's@src/main.gd@stage/decode.gd@' "$entry"
godot --headless --path "$d" --export-release Web "$d/build/decode/index.html"
for n in 1 2 3; do
  node "$tool/run.cjs" "$d/build/decode" 1 decode >"$d/build/decode$n.log" || exit 1
done
python3 "$tool/report.py" "$d"/build/decode*.log

sed -i 's@stage/decode.gd@stage/check.gd@' "$entry"
godot --headless --path "$d" --export-release Web "$d/build/base/index.html"
patch -d "$d" -p0 --fuzz=0 <"$tool/deploy.patch"
sed -i 's@stage/check.gd@stage/warm.gd@' "$entry"
godot --headless --path "$d" --export-release Web "$d/build/warm/index.html"
for pilot in 0 1; do
  for trial in base1 warm1 warm2 base2; do
    node "$tool/run.cjs" "$d/build/${trial%?}" 1 "$pilot" warm >"$d/build/play-$pilot-$trial.log" || exit 1
  done
done
python3 "$tool/report.py" "$d"/build/play-*.log
```

The microbenchmark loads each original resource, then independently reads
and decodes its embedded WebP in Godot and in a dedicated worker. It requires
byte equality for all RGBA pixels before creating the replacement texture.
The two GL columns measure CPU wall time inside 2048-wide texture submission
calls, included respectively in load and create. They do not measure GPU
completion. Decode timings are separate trials, so do not add these columns.
Worker time spans posting the compressed buffer through receipt of RGBA.
The copy column includes Godot image construction. The in-game test starts
one worker job at a time after the pilot is selected, leaving ResourceLoader
to handle any page missing at deployment. Deploy is the final post-draw
interval labelled start. Check the entire start sequence and the next
unarmed frames for displaced costs.

### Results on 8a1c72e

Three clean Chromium 156 launches matched all six sheets byte for byte.
Median Nyx play/scene/bare WebP decode took 125/181/95 ms separately,
versus 8/4/2 ms inside GL calls during normal loads. Worker submission
took 8/14/2 ms and the worker returned after 195/209/74 ms. The bridge
copy plus texture creation took under 8 ms per Nyx sheet by summed
medians. Cold GPU calls varied considerably.

Two serial Nyx pairs (base, warm, warm, base) gave conflicting results.
Deployment took 1212 → 727 ms and 1373 → 2138 ms. In the slow worker
trial the pre-draw to post-draw span alone reached 1579 ms versus 602 ms
in its control. Both worker trials completed all three pages, skipped
Vega's scene and reached pickup at simulation time 1.317 s. Vega warmed
both remaining pages in a separate smoke run. Keep this experimental.
Investigate first-use rendering stalls and test an early press, rapid
swaps, decoder failure and memory pressure before any production use.

## First gameplay render trace

In a fresh staged project, copy check.gd, render.gd and pixels.gd into
stage/. In src/main.tscn replace src/main.gd with stage/pixels.gd.
Export Web release as index.html. Run with the local Chromium runner.

```sh
export CHROMIUM=/usr/bin/chromium
tool=tools/hero-load
for pilot in 0 1; do
  node "$tool/run.cjs" "$d/build/web" 1 "$pilot" render >"$d/build/frame$pilot.log" || exit 1
done
python3 "$tool/render_report.py" "$d"/build/frame*.log
node "$tool/run.cjs" "$d/build/web" 1 0 render pixels
cp "$tool/interrupt.gd" "$d/tests/"
godot --headless --path "$d" -s tests/interrupt.gd
```

Compare the six fixed-clock cabinet hashes in separate launches before
and after the runtime change. The interruption test uses the patched drop.
The render probe times WebGL calls on the JS thread with no added fences.
Status includes waits in shader/program queries during draw. Upload includes
texture submissions before and during draw. Gap is the longest interval
between instrumented calls and can include scheduling, GPU backpressure
and unrelated work. Sub-millisecond totals may round down or be omitted.
The first two intervals end on deployment and the following gameplay draw.

On the d309c7d baseline, use CAPTURE=/absolute/new/file.json on a render
run to collect the opening shader sources locally. Use PRIME pointing at
that file to try linking disposable copies during selection. Keep the
capture outside version control. Both trials still linked 28 programs on
Nyx deployment. To exercise the separate five-material experiment instead,
copy targeted.gd to stage/ and use stage/targeted.gd as the entry script
on the unpatched baseline. That test requests extra redraws and includes
the conveyor. Neither experimental path belongs in a shipping build.

### Measured on d309c7d, Chromium 156 software rendering

For the smaller experiment, apply `patch -d "$d" -p0 --fuzz=0 <tools/hero-load/pickup.patch` in a disposable stage before export. This uses only three
existing warmup draws, one each for the pickup pool, shadow and weapon.
The six cabinet hashes matched. Both commanders matched unwarmed weapon
transforms and visibility at each of five simulated interruptions.

| Nyx runs | New links, first two draws | First two intervals (ms) | First four menu intervals combined (ms) |
|---|---:|---:|---:|
| Baseline | 17 + 11 | 2434, 2336 | 832, 836 |
| Pickup only | 2 + 11 | 1982, 2022 | 1582, 1065 |
| Pickup and conveyor trial | 2 + 6 | 1706, 1927 | 1302, 1573 |

One Vega baseline and pickup run went from 18 to 3 links on deployment
but 2035 to 2125 ms across both frames. Keep these experiments out of
production. The early menu can regress and a large gap before the next
frame remains unattributed. Capture animation-frame scheduling and
main-thread work separately before changing the loading order again.

### Resolving the post-draw gap

For runs using the callback probe, the five disjoint times cover the tail
of the prior animation callback, time outside both callbacks, entry to
first tracked GL call, first tracked call to pre-draw, then drawing.
Physics is an overlapping measurement from the paired simulation trace.
Outside time can include browser scheduling, other work and GPU backpressure.
The reporter rejects missing callbacks and mismatched simulation times.

On cfffd97 Chromium software rendering, the first unarmed interval included
432–497 ms outside callbacks and 382–684 ms of physics across three launches
(Nyx, Vega, Nyx). Physics accounted for almost the entire callback before
the first tracked GL call. Treat this separately from shader waits during
draw. This probe does not attribute physics to individual methods.
