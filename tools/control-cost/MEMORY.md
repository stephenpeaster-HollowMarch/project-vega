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
