# Repeated campaign memory

Start with the disposable stage in README.md on b0ee8be, which includes
the sword guard. The profiler branch is based on 892c51f. When starting
from that older revision, copy the integrated sword_edge.gdshader from
b0ee8be into the temporary stage before export. Never deploy this build.
Requires Linux smaps_rollup access for Chromium's own processes.

```bash
set -eu
t=tools/control-cost
export CHROMIUM=/usr/bin/chromium MEMORY_RUN=1 TRACE_RUN=1
export CPU_RATE=1 AUDIO_PROBE=suspend LOCAL_ONLY=1
bash "$t/export.sh" "$d"
node "$t/run.cjs" "$d/build/web" >build/repeat.jsonl 2>build/repeat.log
python3 "$t/memory_report.py" build/repeat.jsonl build/repeat.log
```

The three Easy campaigns use the pilot from STALLED_FRAMES.md in one
fresh Chromium page and Godot scene, with normal CPU speed, SwiftShader
and suspended Web Audio. The fixture accepts the default score initials,
uses the cabinet menu action, waits two seconds of menu time, then
inserts a coin and starts the next game. It does not reload, manually
clear caches, or force garbage collection. The local fixture lacks
external boss-ending MP4s. The test driver requires three victories.
The report checks run order, stage coverage, sample times, matching
finish states and the last return to the menu.

Measurements are taken every 10 simulation seconds and at victory,
scoreboard and menu. Chromium process PSS is summed at each checkpoint,
with shared pages counted proportionally. CDP reports V8 heap usage and
backing storage. WASM is the observed linear memory capacity, not live
allocations. Godot reports texture and buffer memory, scene nodes,
resource count and objects. These categories overlap. Browser counters
are asynchronous and sample maxima can miss brief peaks.

## Results on b0ee8be

All three victories ended at 283.38 simulation seconds with 278 recruits.
The 96 samples cover three runs including the scoreboards and menus.

| Menu after run | PSS MiB | WASM MiB | JS MiB | Texture MiB | Buffer MiB | Nodes | Resources | Objects |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 3724.12 | 344.56 | 66.73 | 383.67 | 63.24 | 285 | 432 | 3133 |
| 2 | 5274.08 | 413.50 | 93.79 | 383.55 | 63.24 | 285 | 432 | 3136 |
| 3 | 6722.58 | 413.50 | 135.16 | 383.55 | 63.24 | 285 | 432 | 3136 |

The second and third returns added 1550 and 1449 MiB of PSS. Separate
Linux process checks during run three showed renderer RSS increasing
from 4,263,588 to 5,194,792 KiB while GPU process RSS fell slightly.
The Godot counts and WASM capacity plateaued. The JS heap rose 41 MiB
on the last return, insufficient to explain the whole increase.
Repeat with audio processing active and compare equivalent durations
with the inspector detached to isolate harness effects before calling
this a game leak. This is not a physical phone memory measurement.

## Use running audio for the repeat-play baseline

Reuse the same export and environment above, changing only the audio mode
for the second launch. Keep suspension as a separate stress case.

```bash
AUDIO_PROBE=observe node "$t/run.cjs" "$d/build/web" >build/active.jsonl 2>build/active.log
python3 "$t/audio_report.py" build/repeat.jsonl build/repeat.log build/active.jsonl build/active.log
```

The audio clock advanced at all 96 checkpoints. Each victory matched
the suspended test at 283.38 seconds and 278 recruits. The earlier
suspended run used the suspension shim but predates clock logging.
The active run also recorded process categories. Values are PSS in MiB.

| Menu | Suspended total | Active total | Active renderer | Active GPU | Active audio service |
|---|---:|---:|---:|---:|---:|
| 1 | 3724.12 | 2394.07 | 1127.18 | 1115.82 | 23.14 |
| 2 | 5274.08 | 2515.77 | 1236.73 | 1128.75 | 23.11 |
| 3 | 6722.58 | 2489.48 | 1209.71 | 1130.64 | 23.07 |

The roughly 1.5 GiB per return growth did not recur with audio running.
The active session added 122 MiB then released 26 MiB between menus.
Sampled peaks still rose from 2461 to 2619 to 2712 MiB. JS heap usage
at menu increased from 67 to 136 MiB. Check retained JS with inspector
logging disabled before attributing that growth to game code. One pair
of desktop sessions cannot establish the cause or predict phone usage.

## Standalone Chromium cross-check

Reuse the same memory export, Linux Chromium and Node dependencies above.
Python needs psutil. The test uses a temporary Chromium profile, logs
game markers to stderr and reads Linux smaps_rollup for the process tree.
There is no DevTools connection, heap sampling or pixel readback.

```bash
set -e
DETACHED=1 node "$t/run.cjs" "$d/build/web" >build/detached.jsonl 2>build/detached.log
python3 "$t/memory_report.py" build/detached.jsonl build/detached.log --detached
```

The local test page wraps the game in a 270×480 iframe and uses synthetic
keys for the opening. Audio autoplay is allowed. On the b0ee8be fixture,
all 96 samples had an advancing audio clock. Each Easy victory again took
283.38 simulation seconds and ended with 278 recruits.

| Return | Total PSS MiB | Renderer MiB | GPU MiB | Sampled peak total MiB |
|---|---:|---:|---:|---:|
| 1 | 2414.92 | 1076.96 | 1124.98 | 2551.46 |
| 2 | 2516.26 | 1167.29 | 1137.28 | 2589.60 |
| 3 | 2494.92 | 1152.97 | 1131.01 | 2725.00 |

Menu changes were +101 and −21 MiB. Both running-audio tests lack the
roughly 1.5 GiB growth per return seen under forced suspension. No owner
for a game leak is established. Keep tracking peak memory separately.
Compare trends within each session. Process enumeration includes zygotes
here, browser flags differ and the game reported 49 vs 63 MiB of menu
buffers across harnesses. This test cannot isolate JS retention or
predict physical phone memory.
