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

## Where pack copying ends

Use the same export with the matching Godot 4.7.2 Web template.

```sh
BOOT_PACK=1 CHROMIUM=/usr/bin/chromium node tools/phone-profile/run.cjs "$stage/build/web" build/early.js >build/pack.jsonl
python3 tools/phone-profile/results.py build/pack.jsonl
python3 tools/phone-profile/pack.py build/pack.jsonl "$stage/build/web/index.pck"
```

Only the local server response changes. The probe timestamps the Wasm
instantiation callback, runtime and filesystem initialization, the single
copyToFS call and entry to callMain. It records requested read offsets
through the first draw. Match the starting byte to the exact export's
pack directory, grouping consecutive reads of the same entry. Counts
include revisits. Reads of headers, padding and the index are excluded
from the file groups. Reading and tracing incur overhead.

| Interval in ms | Learning | Replaying |
|---|---:|---:|
| Wasm instantiated to filesystem init start | 9.3 | 12.4 |
| Filesystem initialization | 107.7 | 75.3 |
| Filesystem ready to pack available for copy | 2863.0 | 2673.5 |
| Copy 176,090,460 bytes into filesystem | 129.6 | 168.0 |
| Enter main to first main.gdc read | 1780.1 | 1809.9 |
| First main.gdc read to game ready marker | 3132.1 | 3499.1 |

The pack availability interval includes waiting for the local loader.
Exclude it when considering already-resident data. The copy takes about
3% of copy plus main-to-ready on this machine. Both pages saw 92 script
read groups before ready. The intervals immediately following these
groups sum to 712 / 626 ms. They include unrelated work and miss any
parsing resumed after dependencies. Native parser time remains unknown.
Do not allocate the reported phone interval by these ratios.

Both pages next show a 1714 / 1025 ms interval beginning with the
turns texture read and containing one texture submission. Another
1909 / 1153 ms interval begins at allies.png.import and contains 35
submissions. The latter is not a measure of reading a tiny import file.
Instrument soldier image readback, mip generation and texture creation
separately (bridge.gd soldier) before recommending a change. Neither
interval is part of the copy. Leave production loading intact.

## What happens before ready

Run the following on a BOOT_PACK trace. The latest probe also measures
readPixels and getBufferSubData. Earlier traces omit that column.

```sh
python3 -B tools/phone-profile/windows.py build/pack.jsonl "$stage/build/web/index.pck"
```

Partition each marker interval by changes in pack entry. Include the
leading window before any read and combine revisits. Check elapsed time,
texture counts and, when present, readback time against the independent
marker totals. Rank by the smaller duration across the two pages to
reduce the influence of single spikes. These are locations in the
loading sequence, not timings of individual files or predicted savings.

Top ten from the original pack trace, callMain to ready, milliseconds.

| Last read or boundary | Learning | Replay | Needed for cabinet? |
|---|---:|---:|---|
| UID cache | 1414 | 1445 | Engine setup, 75 texture calls here. Keep. |
| Main scene | 525 | 501 | Required root. Includes 12 texture calls. |
| Before first file | 231 | 195 | Engine setup. |
| Vega faces | 180 | 265 | HUD and other screens. Test loading after cabinet opens. |
| Turning coin | 155 | 287 | Yes, visible before insertion. |
| Powers script | 147 | 137 | Current script dependency. No isolated parser timing. |
| Main script | 189 | 135 | Required. |
| Vega menu | 115 | 270 | First title painting. |
| Stage backgrounds | 115 | 114 | Used by draw_select. Must be ready before immediate selection. |
| Cabinet | 135 | 106 | Required. |

The two texture candidates together span 295 / 379 ms. Preserve early
input and check all direct-start routes before moving either. Across all
entries the windows following texture reads account for 1280 / 1588 ms
and those following compiled script reads for 712 / 626 ms. The UID
window alone includes more than two thirds of pre-ready texture calls.
Optimizing a UID file based on that label would misattribute engine work.

## Stage readbacks

A fresh pair with readback timing enabled on the same export gave
the following stage results. Each row lists learning / replay times.
The harness observes existing WebGL calls and never requests a read.

| Size | readPixels ms | Following mip levels | Texture API ms |
|---|---:|---:|---:|
| 1536×256 | 81.8 / 36.4 | 11 | 0.2 / 0.6 |
| 2304×2304 | 268.3 / 167.0 | 12 | 6.1 / 68.3 |
| 1024×1024 twice | 57.2 / 104.1 total | No matching chain | — |

The first two reads match the enemy and ally atlas sizes and order
in bridge.gd soldier. Each is immediately followed in the texture log
by all levels down to 1×1. Their combined read time was 350.1 / 203.4
ms out of 5220 / 5930 ms building the stage. This includes waiting for
earlier GPU work. CPU mip generation is outside both API timings.
The turns texture window was 1070 / 963 ms including 258 / 127 ms of
texture calls. No readbacks occurred in that window.

First test whether importing the same full mip chain and storing the
enemy trim as metadata can remove the round trip. Compare every level
and the trim with the existing runtime result, check shared uses of
the base atlas and measure pack growth before considering a change.
Validate on hardware because waits may simply move to a later call.

## Wave 2 and 3 payload inventory

Use a fresh output folder and the same Web export used for the traces.
The splitter writes another copy of the game in pieces. The audit validates
the header and every piece digest against the original pack.

```sh
git show 542048b:tools/bridge3d/split_pack.py >build/split_pack.py
mkdir -p build/chunks
python3 build/split_pack.py "$stage/build/web" build/chunks
python3 -B tools/phone-profile/waves.py "$stage/build/web/index.pck" build/chunks/pieces.json build/pack.jsonl
```

All four pages read the same 14 later-wave model and texture entries by
the first draw. Neither audio entry appeared. Times are the ranges of
stage read windows over four pages, with the same caveats as above.

| Gameplay group | Candidate bytes | Entry sizes touched at boot | Window ms |
|---|---:|---:|---:|
| Wave 3 Thresher | 7,293,390 | 7,293,390 | 301–619 |
| Wave 2 Queen | 5,255,356 | 5,240,417 | 195–384 |
| Wave 3 train | 4,284,178 | 4,239,543 | 147–188 |

These 16,832,924 bytes represent 9.56% of this local 176,090,460-byte
pack. They occupy eight mixed pieces out of 64. Zero pieces contain
only these candidates. The existing loader assembles the full pack.
Skipping any of the eight would omit unrelated entries. Moving only
the files would also break current static preloads. No measured startup
saving or production download reduction follows from this inventory.

- Train first for an isolated experiment. hazards.gd selects the train
  at stage 2. barrier.gd preloads the locomotive and wagon scenes,
  each with a dedicated texture. Include h_train.ogg, keep warning,
  laser and barrier assets shared. See ../train-cost for the earlier
  isolated late mount. Check train spawn in the developer menu too.
- Thresher has the largest window. Its scene, color and normal maps,
  drum skin and cap, and yard.png belong together. Keep drum.ogg
  because sound.gd also uses it during charge. Keep hive.gdshader
  shared with yard.gd. Retain the shared fire textures.
- Queen uses the scene, color texture, hive.png and hive_crimson.png,
  plus queen.ogg. Both hive variants are static preloads even though
  venom selects one. Preserve both and the current selection.
- Before testing either boss separately, account for bridge.gd constructors
  (1251–52, 1291–92), prewarm (1789), visibility, fall, lighting and
  effect references even outside fights. Verify direct wave entry, boss
  shortcuts, retry and regular transitions, including the first attack.
  Keep all shared materials and remaps available. No game edits here.
