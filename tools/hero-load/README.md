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
