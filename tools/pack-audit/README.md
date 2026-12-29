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
