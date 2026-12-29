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
