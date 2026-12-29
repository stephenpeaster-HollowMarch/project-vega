# Lossless Web delivery audit

Godot 4.7.2, claude/wave3-01 at 97dc9e8, including the existing boss
map removal. Reproduce from the repository root in a disposable stage:

```bash
set -eu
d=$(bash tools/bridge3d/prepare.sh)
godot --headless --path "$d" --import
bash tools/bridge3d/compress.sh "$d"
godot --headless --path "$d" --import
godot --headless --path "$d" --export-release Web
python3 tools/pack-audit/audit.py "$d/build/web"
```

| File | Original bytes | gzip - level 9 | Bytes saved |
|---|---:|---:|---:|
| index.wasm |39,514,754|10,054,758|29,459,996|
| index.pck |80,702,168|79,888,706|813,462|

The pack has 49.75 MB of textures, 19.21 MB of movies, 6.53 MB of
audio resources and 4.43 MB of scenes. No identical whole entries found.
This does not rule out unused or partially shared content. Whole-pack gzip
alone falls well short of the 10 MB pack target. Audit does not modify files.

## Optional split-file host support

Prefer HTTP compression where supported. Check actual transferred bytes
before enabling this option. Only use it for a host serving raw binary parts
without automatic compression. The gain above assumes raw transfer and
excludes the small HTML change. There is no reduction to WASM runtime memory.

On a fresh Web export, run the normal artifact step with an extra flag,
for example `python3 tools/bridge3d/artifact_page.py "$d/build/web/index.html" 5 --gzip-engine`
for five game parts. Include the additional engine-gzip.bin alongside
both original engine parts. Serve it as opaque bytes without a gzip
Content-Encoding header. Update the files together. Storage increases by
10.05 MB. Modern browsers stream one compressed engine through DecompressionStream.
Older browsers and missing-file responses use the original two files.
Corruption after streaming starts will fail loading, so verify checksums
after staging. Without the flag the generated page is byte-identical.

## Local regression check

Use the disposable video fixture from commit 81eca52 with Playwright and
Chromium. It uses the same byte-identical engine. No production data needed.

```bash
git archive 81eca52 tools/film-cost | tar -x
probe=$(bash tools/film-cost/stage.sh)
web="$probe/build/web"
cp "$web/index.html" "$web/check.html"
python3 tools/bridge3d/artifact_page.py "$web/check.html" 2 --gzip-engine
CHROMIUM=/usr/bin/chromium node tools/pack-audit/check.cjs "$web"
```

Three Chromium launches completed video playback through the probe's
end signal. Request assertions cover gzip success, absent decoder and
a missing compressed file. This tests local functionality only. No live
hosting or phone measurements were taken.

## Hidden weapon rig

Both commander rigs hide the gun node in bridge.gd. The visible weapon
comes from the film, and the road pickup uses drop.gd. Retain the node,
scale and hand transforms but omit its hidden mesh from the staged game.
The original model stays available in the source tree.

On the same compressed stage as above, rebuilding without the cannon scene,
three maps and their import records reduced 80,702,168 bytes to 79,788,124.
All 46 remaining textures were identical. Only the UID cache and heroine.gdc
changed among shared entries. This saving is independent of engine gzip.

For before/after tests copy rig.gd into each disposable project's tests
directory and run from the repo root with absolute stage paths:

```bash
for d in "$base" "$candidate"; do
  cp tools/pack-audit/rig.gd "$d/tests/"
  godot --headless --path "$d" -s tests/rig.gd -- "$d/build/trace.bin"
done
cmp "$base/build/trace.bin" "$candidate/build/trace.bin"
```

All 600 samples matched across both heroes and five steering targets.
The trace checks the hidden node, weapon and body transforms, film state,
feet and muzzle. It does not compare rendered screenshots. Keep the films
in the pack for now. The sword preloader and continue screen both expect
synchronous local loads. A network delay at either call could stall play.

## Optional film-backed commander import

Use `BELLES_FILM_RIGS=1 bash tools/bridge3d/prepare.sh` in place of the
normal prepare step in a fresh stage. Leave it disabled for model review
or any build that shows the commander meshes. The post-import script
removes hidden leaf meshes after Godot builds the skeleton and animation
library. Source models and visible film assets stay intact.

After importing both stages, compare the motion traces from the repo root
(set base and trial to the two stage directories):

```sh
for path in "$base" "$trial"; do cp tools/pack-audit/rig.gd "$path/tests/"; done
godot --headless --path "$base" -s tests/rig.gd -- "$base/motion.bin"
godot --headless --path "$trial" -s tests/rig.gd -- "$trial/motion.bin" --film-rigs
cmp "$base/motion.bin" "$trial/motion.bin"
```

Godot 4.7.2 Web export, compressed bridge stage with the hidden cannon
already removed. The two imported scenes went from 1,238,227 to 56,922
bytes combined. All 46 remaining texture entries matched the pre-cannon
reference. The two pilots matched across 600 samples of gun, muzzle,
film, spine and foot state. This measures payload and transform parity.
Phone timing and browser rendering still need verification.

### Browser check of both commanders

Use two disposable compressed stages from the same source revision. These
probe exports replace the local Web output. Never distribute them. From
the repo root with Playwright and Chromium installed:

```bash
set -eu
mkdir -p build
base=$(BELLES_FILM_RIGS=0 bash tools/bridge3d/prepare.sh)
lean=$(BELLES_FILM_RIGS=1 bash tools/bridge3d/prepare.sh)
for dir in "$base" "$lean"; do
  godot --headless --path "$dir" --import
  bash tools/bridge3d/compress.sh "$dir"
  godot --headless --path "$dir" --import
  bash tools/pack-audit/rig_web.sh "$dir"
done
export CHROMIUM=/usr/bin/chromium
for rate in 1 4; do
  export CPU_RATE=$rate
  order=("$lean" "$base" "$base" "$lean")
  if [[ $rate == 4 ]]; then order=("$base" "$lean" "$lean" "$base"); fi
  logs=()
  for i in 0 1 2 3; do
    log="${order[i]}/rig-$rate-$i.log"
    node tools/airborne-cost/run.cjs "${order[i]}/build/web" >"$log"
    logs+=("$log")
  done
  python3 tools/pack-audit/compare_rigs.py "$base/build/web/index.pck" \
    "$lean/build/web/index.pck" "${logs[@]}"
done
```

The probe times synchronous bridge load plus instantiation, then scene
attachment including rig setup. First draw is cumulative from before load
through the first 20 simulated ticks and the post-draw signal, before
pixel readback. It excludes network, engine boot and menu time. It does
not measure input latency or sustained FPS. The test compares 160 hashes
of pose and film state and eight viewport hashes per launch. It checks
matching texture, movie, audio, shader and JSON payloads by entry name.

Godot 4.7.2, Chromium SwiftShader at 270×480, a8fa145. Deltas below are
film-only minus stock in milliseconds. Negative means faster.

| CPU throttle | Run order | Load | Setup | First draw |
|---|---|---:|---:|---:|
| 1× | lean then stock | +3.9 | −58.2 | +65.9 |
| 1× | stock then lean | −45.5 | −155.1 | −664.2 |
| 4× | stock then lean | +980.3 | −37.9 | +152.4 |
| 4× | lean then stock | +362.4 | −398.8 | −1080.4 |

All eight launches matched the sampled frames and poses. The probe pack
shrank by 1,180,384 bytes with 203 identical media, shader and data entries.
Setup was faster throughout, while load was slower in both throttled pairs.
First draw improved in only two pairs. Keep the import optional for
size savings until a device test establishes its startup impact.
