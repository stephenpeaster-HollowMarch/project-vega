# Three-wave frame intervals

Use the disposable stage from README.md at 892c51f. This is a profiling
fixture only. The export restores its input scripts but leaves the
instrumented Web package in place. Never deploy the diagnostic.

```bash
set -eu
t=tools/control-cost
export CHROMIUM=/usr/bin/chromium
TRACE_RUN=1 bash "$t/export.sh" "$d"
TRACE_RUN=1 CPU_RATE=4 LOCAL_ONLY=1 AUDIO_PROBE=suspend \
  node "$t/run.cjs" "$d/build/web" >build/wave-trace.jsonl 2>build/wave-trace.log
python3 "$t/stalls.py" build/wave-trace.jsonl build/wave-trace.log
```

The game starts on the cabinet. Chromium presses 1 at commander selection
for Easy and launches Vega. The pilot supplies goals, lane choices, skill
and orbital requests. The fixture models a returning player who has done
the mortar lesson. It leaves the fixed simulation, formation, health,
enemy counts, waves and render path intact. Boss ending MP4s are absent
from the local single-package fixture. AudioContext remains suspended to
isolate the rendering run from a cabinet stall. No network throttling is
applied. The CPU slowdown is Chromium emulation. SwiftShader, logging
and readback-independent browser scheduling are part of the measurement.

Each sample ends at Godot frame_post_draw. Between covers time until the
next first physics wake, including browser scheduling and any GPU
backpressure. Draw is frame_pre_draw to frame_post_draw. Battle and sync
are the sums of Battle.tick and battlefield.sync in the wake-to-pre-draw
window. Other CPU is its remainder. No GPU timer or compositor completion
is implied. The largest component is a timing attribution. Adjacent
events and texture changes are correlations, not proof of root cause.
The report rejects incomplete runs unless explicitly passed --partial.

The driver starts from the cabinet's unarmed opening, runs toward the
weapon spot, then returns to the normal row. To check its route in the
headless simulation without changing any tracked game scripts, run in
the same disposable stage before or after the export.

```bash
(
  set -eu
  test ! -e "$d/src/pilot.gd"
  cp "$t/pilot.gd" "$d/src/pilot.gd"
  trap 'unlink "$d/src/pilot.gd"' EXIT
  godot --headless --path "$d" -s "$PWD/$t/validate.gd"
)
```

The headless check won Easy at 283.38 simulation seconds with three HP
and 278 recruits. The same policy lost on Medium, so this measurement
does not represent higher difficulties. A separate cabinet diagnostic
reached movement at 4× with audio suspended on loopback. The earlier
timeout also used a network throttle, so audio causality is unresolved.

## Ranked trace on 892c51f

One Easy victory, 2,151 sampled frames, 687.92 s elapsed for 283.38 s
of battle. Median interval 310.1 ms. These are isolated software-renderer
stress results at 270×480 and 4× CPU throttle, not device performance.

| Frame | Wave | Battle s | Stall ms | Largest measured component and context |
|---:|---:|---:|---:|---|
| 1 | 1 | 0.13 | 4963.2 | Other CPU 3158.7, draw 1214.7, first active ticks |
| 528 | 1 | 70.10 | 1954.5 | Other CPU 1699.5, 363 enemies and 259 recruits |
| 2 | 1 | 0.27 | 1307.9 | Between frames 1151.6, immediately after opening stall |
| 798 | 2 | 105.80 | 1181.8 | Other CPU 965.4, knockout transition, texture memory −12.34 MiB |
| 1972 | 3 | 260.27 | 1112.1 | Other CPU 875.2, 413 enemies and 300 recruits |
| 1406 | 3 | 185.48 | 1091.2 | Other CPU 840.9, knockout transition, texture memory +8.38 MiB |
| 295 | 1 | 39.33 | 962.9 | Draw 528.5, 93 calls |
| 846 | 2 | 111.77 | 941.9 | Draw 537.9, 54 calls, no active horde |
| 5 | 1 | 0.67 | 931.9 | Draw 540.5, texture memory +2.48 MiB |
| 311 | 1 | 41.47 | 880.4 | Other CPU 472.5, texture memory +2.57 MiB |

Battle.tick totals at most 10.8 ms on these ten frames. The residual
CPU interval includes engine waits and uninstrumented work. Split it
into script phases and trace browser long tasks before blaming specific
functions. Target the first gameplay draw and the two knockout handoffs
first. No evidence here supports cutting the horde.
