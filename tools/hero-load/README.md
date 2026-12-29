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
