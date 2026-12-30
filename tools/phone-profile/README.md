# Web boot measurements, batch 508

Godot 4.7.2 Web release, gameplay source 542048b, 384×680 Chromium
SwiftShader. Use the standard bridge3d prepare.sh stage with imports
and Web export, no game edits. From the profiling checkout run

```sh
git show 542048b:tools/bridge3d/early_shaders.js >build/early.js
CHROMIUM=/usr/bin/chromium node tools/phone-profile/run.cjs "$stage/build/web" build/early.js >build/boot.jsonl
python3 tools/phone-profile/results.py build/boot.jsonl
```

The local server uses the standard Godot HTML. The harness injects the
revision's shader helper before engine startup, learns sources in one
fresh context and supplies them to a second fresh context in the same
browser. This bypasses IndexedDB and the production loader. No camera
cutout or browser movies. Time starts inside the page before early.start,
excluding injection and parsing the saved list. The ready interval includes
loopback transfer. Do not compare total times with cached phone startup.

## First pair

Intervals end at the named marker. Each pair is learning / replaying.
API time is wall time inside selected raw WebGL calls, including waits
for prior work. It is part of elapsed time, not exclusive GPU cost.
Payload is nominal uncompressed data supplied to texImage2D including
repeated dimensions and mip levels, excluding null allocations and row
padding. Both runs had identical totals and draw counts.

| End marker | Elapsed ms | Shader API ms | Links | Texture API ms | Payload MiB | Draws |
|---|---:|---:|---:|---:|---:|---:|
| Early issue | 1 / 288 | 0 / 10 | 0 / 153 | 0 | 0 | 0 |
| Ready | 5118 / 13387 | 186 / 56 | 20 / 0 | 214 / 435 | 64.32 | 0 |
| Stage | 4848 / 5310 | 0 | 0 | 405 / 446 | 294.77 | 4 |
| Built | 545 / 464 | 0 | 0 | 0 | 0 | 0 |
| Drawn | 8047 / 2673 | 6100 / 1233 | 133 / 0 | 15 / 18 | 94.73 | 173 |

All 153 programs hit on replay. Even with zero new links, the first
draw interval spent 899 ms in getProgramParameter and 335 ms in
getShaderParameter (rounded separately). Inspect synchronization at
those queries before changing the warmup. The large shift into ready
precludes claiming an overall speedup. Repeat with production loading.

The next seven requestAnimationFrame samples showed no new links or
texture submissions. Draw counts were 169 twice then 116 five times.
These samples are browser callback boundaries, not instrumented calls
to prewarm or proof of display time. The four-step prewarm does not
appear to be recompiling programs across frames.

| Interval | Dimensions | MiB | Candidate by PNG size | Next test |
|---|---|---:|---|---|
| Stage | 4096×3840 | 60 | turns.png | Check menu dependencies before moving. |
| Stage | 2304×2304 | 40.5 | allies.png sized, aggregate | Test staging squad work after first picture. |
| Drawn | 256×256 | 32.38 | multiple | Trace owners before grouping. |
| Drawn | 2048×2980 | 23.28 | vega_play.png | Keep until visibility verified. |
| Drawn | 1590×2832 | 17.18 | either unleash glass | Trace whether required by first menu. |
| Drawn | 2048×1216 | 9.5 | vega_scene.png | Verify menu use. |

Dimensions alone cannot prove ownership. No deferral is approved by
this test. Next separate pack copy and script initialization and trace
resource identities before ranking menu dependencies.
