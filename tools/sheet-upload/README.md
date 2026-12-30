# Fire and ash Web upload costs

Use a fresh disposable stage imported from bd99385 as described in
[depth-cost](../depth-cost/README.md), through the import step. This
overwrites the temporary main scene and Web export. Keep the same
Godot 4.7.2, Chromium and Playwright environment.

```bash
set -eu
export CHROMIUM=/usr/bin/chromium
web="$(tail -1 build/depth/stage-path)/build/web"
bash tools/sheet-upload/export.sh
node tools/sheet-upload/run.cjs "$web" >build/depth/uploads.jsonl
python3 tools/sheet-upload/results.py build/depth/uploads.jsonl
bash tools/sheet-upload/export.sh check
BRIDGE_CHECK=1 node tools/sheet-upload/run.cjs "$web" >build/depth/preload.jsonl
```

Six fresh Chromium pages in one process use every ordering of the three
sheets. Each page runs SwiftShader at 270×480 with the DevTools CPU
throttle set to 4. The probe loads each resource from the mounted PCK,
retains the reference, verifies cache identity and samples it with a
Sprite2D. Each sheet generated one matching WebGL upload per page.
Memory is the change in Godot texture memory after three settle frames.
The first sheet can also pay initialization costs. All times are medians
in milliseconds. Separate medians should not be added.

| Sheet | Godot bytes | Cold load | Cached load | texImage2D | Through first draw |
| --- | ---: | ---: | ---: | ---: | ---: |
| ash | 12,582,904 | 669.90 | 0.10 | 116.70 | 756.00 |
| flame | 9,786,700 | 483.95 | 0.80 | 29.60 | 607.95 |
| tongues | 5,592,404 | 190.85 | 0.10 | 3.25 | 271.25 |

Total reported residency is 26.67 MiB. The three imported CTEX files
occupy 4,904,436 bytes before pack compression. WebGL submission measures
time in the browser API, including any stalls. Cold load includes resource
decoding and synchronous submission. First draw runs from the start of
loading through the next post-draw callback. The separate pixel readback
in the log forces synchronization and is excluded from first draw.
No isolated GPU duration, network latency, combat frame or physical phone
performance is inferred. Cold load varied widely, e.g. 409–1541 ms for ash.

## Startup check

Run `python3 tools/sheet-upload/results.py build/depth/uploads.jsonl build/depth/preload.jsonl`
after the second export. A fresh page loads the original bridge script
without constructing the scene. All three previously uncached paths
were present in ResourceLoader immediately afterward. The trace recorded
202 upload calls including all three dimensions. Dimensions alone cannot
identify individual assets. The bridge is loaded during main scene
initialization, so shifting these costs into first combat use risks a
new stall. This check does not measure first-use shader compilation.
One 4096 × 3840 submission took 1669 ms. The dimensions match turns.png.
Repeat and isolate that resource before attributing the delay.
