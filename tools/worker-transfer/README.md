# Worker transfer experiment

Temporary Web builds only. Keep the existing game unchanged. Start with
the opening probe and build/factors.cjs from tools/music-ready/FACTORS.md.
Use a fresh output directory. The worker is generated from loader.js in
4dbc273 to reuse the same chunk order, batching, backoff and retry path.
The main thread retains the gate and filesystem handoff. A transferable
ArrayBuffer carries the decompressed bytes. The worker holds a readiness
flag until the main thread acknowledges completion. Asset requests use
absolute URLs because the worker runs from a blob.

```bash
set -eu
export CHROMIUM=/usr/bin/chromium
base="$out/retained"
python3 tools/worker-transfer/prepare.py "$base" build/worker
node build/worker/recovery.cjs "$base"
patch -o build/compare-worker.cjs build/factors.cjs <tools/worker-transfer/compare.patch
PACK_BYTES_MS=5000 bash tools/worker-transfer/bench.sh "$base" build/worker-results
PACK_BYTES_MS=1250 bash tools/worker-transfer/bench.sh "$base" build/worker-slow
python3 tools/worker-transfer/report.py build/worker-results
python3 tools/worker-transfer/report.py build/worker-slow
```

## Checks and limits

The recovery test uses Chromium with intercepted local requests and a
mock filesystem sink. It drops three attempts on a wave-two chunk and
simulates reconnection. A wave-three request returns HTTP 503 once.
Both pack hashes matched, with the 70 unaffected chunks requested once.
The test includes delayed arrival after the gate and prohibits staging
before successful recovery.

Each speed uses four fresh Chromium processes in main, worker, worker,
main order on a 270×480 SwiftShader viewport. Only pack chunks are
paced. The loopback server schedules each complete chunk after 40 ms
plus queued transmission time at the stated aggregate rate, so page
and worker requests face the same limit. Actual completion can be later.
This differs from the CDP settings in FACTORS.md. No physical device or
real network is represented here.

All opening trials run 32 game seconds, check the same opening pack,
51 chunk requests, active audio, 163 boss mixes, playback properties
and overlapping enemy and squad checkpoints. The timer starts at the
coin-ready marker. Combat p95 uses advancing samples with a live enemy
and no hit stop. A negative time relative to play means prefetch finished
before combat. The main-thread loader and worker both reduce concurrency
from 12 to one when play starts. A faster initial transfer can avoid that
throttle entirely. This measures the combined scheduling outcome rather
than isolated CPU time.

## Results

| Rate | Pair | Main ready s | Worker ready s | Worker relative to play s | Combat p95 main / worker ms |
| --- | --- | ---: | ---: | ---: | ---: |
| 40 Mbps | 1 | 49.77 | 3.57 | −0.72 | 545.7 / 590.2 |
| 40 Mbps | 2 | 57.25 | 5.14 | −0.92 | 610.3 / 625.2 |
| 10 Mbps | 1 | 76.97 | 18.44 | +13.85 | 656.1 / 491.8 |
| 10 Mbps | 2 | 59.23 | 18.44 | +13.74 | 561.7 / 650.6 |

The worker delivered the next pack 41–59 seconds earlier in these trials.
At 10 Mbps both workers were still fetching during combat. The two
frame-time comparisons at that rate went in opposite directions. At
40 Mbps both worker runs had higher p95. Much of the variation was
between engine frames. Two pairs per speed on software rendering cannot
establish a phone frame-rate benefit or a reduction in wave transition
waits. Keep the shipping loader unchanged. Next isolate logging overhead
and measure actual boundary waits before considering integration.
A production candidate would also need a fallback for blocked workers
and testing through real engine mounts on mobile browsers.
