# Scheduling the second pack

Use the retained Web export and build/profile.cjs from
[the boundary probe](../music-ready/BOUNDARY.md). Keep the same Playwright
environment and start with a fresh directory for results.

```bash
set -eu
export CHROMIUM=/usr/bin/chromium
python3 tools/pack-scheduling/prepare.py "$out/retained"
bash tools/pack-scheduling/run.sh "$out/retained" build/scheduling
python3 tools/pack-scheduling/report.py build/scheduling
node tools/pack-scheduling/trace.cjs build/scheduling/delay1.jsonl
```

A local Chromium probe uses the same retained pack, Easy Vega pilot,
270×480 SwiftShader viewport, 40 Mbps simulated network, 40 ms latency,
CPU rate 1 and 500 ms process group sampling throughout. It stops after
12 wave-two frames. Both schedules suppress menu prefetch and request
one chunk at a time during play. Each yields to the next animation frame
and a timer before issuing another request. Delay starts at the first
draw at or beyond game second ten. Slice starts at the first playing draw.
The same browser trace hook handles both. No shipping files change.

The report checks the opening bytes, first transition tick and squad size,
matching enemy, boss and squad states at shared combat ticks, active audio,
music properties, 163 boss audio slices and the three setup steps.
Lead is wall time from pack ready to the gate. Resume includes the
intentional knockout hold, from the last wave-one draw through the first
advancing wave-two draw. Combat p95 excludes hit stop and empty frames.

| Run | Lead s | Combat p95 ms at 10 / 30 / full wave | Worst held frame ms | Resume ms |
| --- | ---: | ---: | ---: | ---: |
| Delay 1 | 115.9 | 400.5 / 359.3 / 391.6 | 406.9 | 1279.7 |
| Slice 1 | 160.0 | 519.8 / 420.7 / 490.9 | 602.2 | 1998.5 |
| Slice 2 | 193.7 | 366.1 / 365.0 / 573.1 | 748.8 | 2359.4 |
| Delay 2 | 165.7 | 509.9 / 477.5 / 597.0 | 854.0 | 2169.8 |

Both pairs reached the gate with the pack ready. The opening p95
difference reversed when run order reversed. Delay had a shorter resume
in both pairs, but the worst held frame went up in the second pair.
Both schedules finished downloading long before the gate. Host drift
and only two pairs preclude choosing a winner. Keep the existing loader.

A separate burst replay of 820 captured frame lines measured 43–55 µs
per frame inside Chromium for parsing and console forwarding, 93–131 µs
including Playwright receipt. Parsing alone measured 0.85–1.10 µs
in Chromium. This excludes Godot formatting, file writes and sampling.
It cannot bound stalls under real rendering load. No physical phone
measurements. Next isolate inflation at fixed request timing.
