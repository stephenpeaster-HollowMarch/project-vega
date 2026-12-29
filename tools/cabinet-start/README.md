# Cabinet launch probe

Copy tools/cabinet-start into both revisions and run the following in each
clean checkout with Godot 4.7.2, matching Web templates, Chromium, Node
with Playwright and Python 3. Only instrument a fresh staging directory.

```bash
set -e
d=$(bash tools/bridge3d/prepare.sh)
godot --headless --path "$d" --import >"$d/import.log" 2>&1
python3 tools/cabinet-start/stage.py "$d"
godot --headless --path "$d" --export-release Web >"$d/export.log" 2>&1
CPU_RATE=1 CHROMIUM=/usr/bin/chromium node tools/cabinet-start/run.cjs "$d/build/web" 1 >"$d/boot.log"
python3 tools/cabinet-start/report.py "$d/boot.log"
```

Run each directory twice in alternate order. Never ship the instrumented
export. Each run uses fresh local storage, loopback and a 270 × 480
viewport. Browser fullscreen and vibration are stubbed. No input, pixel
readback or logging occurs before 12 post-draw signals. The first draw is
measured from navigation using performance.now(). Phase deltas are Godot
clock spans since the preceding marker, not isolated function costs.
In particular the boss span includes both crowd texture initializations,
and the final span includes the rest of game drawing and renderer work.
Post-draw does not measure physical display latency.

## Measurements on ff39b1e

Godot 4.7.2, Chromium SwiftShader, CPU_RATE=1. Milliseconds in launch
order. The trial includes both imported mipmaps and staged raider bounds.

| Build | Bridge script load | Crowd and boss setup | After hero sheets through first draw | Navigation through first draw |
|---|---:|---:|---:|---:|
| Trial 1 | 2554 | 244 | 5639 | 15431 |
| Original 1 | 2281 | 392 | 5140 | 13349 |
| Original 2 | 1987 | 336 | 5664 | 12337 |
| Trial 2 | 2104 | 200 | 4946 | 11805 |

Crowd and boss setup fell by 148 and 136 ms. The earlier resource load
took longer in both pairs. Total launch moved in opposite directions.
Consider the change for memory savings, with a larger Web download.
The next experiment should separate first render work from the time
spent decoding bridge resources and measure input gaps during warmup.
All four launches loaded both Vega sheets before the first cabinet
frame. Nyx loaded neither. The cabinet needs no celebration poses.

## Isolate the first 3D draw

Run `bash tools/cabinet-start/split.sh` from the repository root. The
disposable scene disables viewport 3D only for the first cabinet frame
in split mode. Resource loading, CPU scene construction and clocks
continue normally. The test injects Godot touch events as soon as
cabinet age reaches 0.3 s and again as soon as selection opens. Coin
time is navigation to the scripted tap, not physical input latency.
Deploy is the first post-draw signal with playing set. All times in ms.

| Mode in launch order | First draw | Next gap | Coin | Gap after coin | Deploy |
|---|---:|---:|---:|---:|---:|
| Normal | 13424 | 30 | 13908 | 166 | 16062 |
| Split | 9241 | 4157 | 15425 | 801 | 18912 |
| Split | 7265 | 3786 | 12643 | 330 | 14684 |
| Normal | 11022 | 22 | 11491 | 127 | 13410 |

On e64afd3 with Chromium software rendering at 270 × 480, both pairs
reached input and deployment later with the split. Keep it out of the
player. This measures timing only and does not establish pixel parity.

Two separate diagnostic launches wrapped selected WebGL2 calls, keeping
only calls lasting at least 1 ms. The normal run spent 3699 ms inside
getShaderParameter and 402 ms inside getProgramParameter through first
draw. The split run spent 4399 and 833 ms respectively during the second
frame alone. These are synchronous browser waits which may include
earlier queued work. They do not measure GPU execution or prove that
compilation accounts for every millisecond. The wrappers can perturb
timing. Prioritize testing shader preparation in smaller groups before
deferring the entire first render. No physical device was tested.

## Exact-source shader scheduling experiment

Run `bash tools/cabinet-start/batch.sh "$d"` with the disposable project
printed by split.sh. Use only the local build you just exported. The
first browser run saves a private temporary list of shader types, exact
source strings and submission times. Keep the list out of version control
and out of all game exports. Reports contain counts and timings only.

The next eight fresh Chromium launches use the same list and WebGL
instrumentation. Zero means Godot submits each shader as usual. A batch
starts when the queue empties. Compilation is requested in advance on
the same WebGL context. The driver still handles compilation, all status
checks and linking. A different shader type or source falls back to normal
submission. check_batch.cjs exercises type and source mismatches, shader
reuse, prediction exhaustion and independent contexts. These hooks are
for controlled diagnostics only. A different pilot or build can vary
the request order. Timings exclude generating and transferring the list
to Playwright. The captured sources alone take 15,978,639 bytes or
3,518,139 gzip bytes at level 6.

In the e64afd3 split fixture with 3D always enabled, all 230 requests
before the first cabinet draw had distinct type and source pairs.
By deployment there were 266 requests and 251 distinct pairs. By the
end there were 288 requests and 273 distinct pairs. Simple reuse of
identical shaders within a launch cannot shorten the first draw here.

| Batch size | First draw ms | Earliest coin ms | Deploy ms |
|---|---:|---:|---:|
| 0 | 13963 | 14427 | 16299 |
| 12 | 12677 | 13213 | 15320 |
| 12 | 14009 | 14512 | 16656 |
| 0 | 11545 | 12026 | 14023 |
| 64 | 13937 | 14394 | 16426 |
| 0 | 13653 | 14174 | 16066 |
| 0 | 11742 | 12316 | 14334 |
| 64 | 12146 | 12779 | 15376 |

All 288 requests matched in each predictive run. The 12-shader queue
won only the first pair. The 64-shader queue delayed deployment by 360
and 1042 ms. Keep this out of production. These are loopback CPU_RATE=1
SwiftShader trials. No device or visual parity claims follow from them.
