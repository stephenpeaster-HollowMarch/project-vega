# Isolated gzip decoding

This diagnostic leaves the shipping loader unchanged. Use the retained
export and generated scheduling runner from [pack scheduling](../pack-scheduling/README.md).
Use a fresh result directory.

```bash
set -eu
export CHROMIUM=/usr/bin/chromium
base="$out/retained"
node tools/pack-inflate/probe.cjs "$base" > build/inflate.jsonl
bash tools/pack-inflate/run.sh "$base" build/isolated
python3 tools/pack-inflate/results.py build/inflate.jsonl build/isolated
```

## Isolated browser measurement

Download each real pack once into an immutable Blob using intercepted
local requests. Run one warmup per mode, then all six orders twice on
the same Chromium page. Check request counts, raw length and SHA-256
against Node's gzip decoder every time. Timing excludes hashing.
Main uses the original DecompressionStream and Response buffer.
Worker runs that code in a warm worker and transfers the resulting
ArrayBuffer. Direct uses the worker but fills an exact-size array from
the stream instead of calling Response.arrayBuffer().

Each row reports medians over 12 trials. Timer is the longest gap between
4 ms main-thread timer callbacks during each decode, including the final
partial interval. Frame is the largest animation callback gap from the
start through the first callback after delivery. Both reflect browser
scheduling as well as decoding. No Godot runtime is active in this test.

| Pack | Mode | Elapsed ms | Timer ms | Frame ms |
| --- | --- | ---: | ---: | ---: |
| Wave 2 | Main | 40.50 | 36.65 | 31.00 |
| Wave 2 | Worker | 36.70 | 4.30 | 17.10 |
| Wave 2 | Direct | 40.30 | 4.45 | 17.20 |
| Wave 3 | Main | 26.55 | 26.50 | 24.90 |
| Wave 3 | Worker | 24.20 | 4.70 | 16.75 |
| Wave 3 | Direct | 20.85 | 4.75 | 16.90 |

The ordinary worker produced shorter peak timer gaps in all 24 paired
comparisons. Direct had no consistent elapsed-time advantage. Test the
simpler worker under load. The timer includes its normal 4 ms interval,
so these values cannot prove a sub-4 ms task budget.

## Browser game check

Use a fresh worker per pack to avoid idle residency. Pass the immutable
Blob after the existing byte check, transfer the result back and keep
the existing raw size check. If worker construction, messaging or decoding
fails or times out, terminate it and decode locally from the same Blob.
The recovery probe verified both modes with a mock filesystem, three
dropped requests, reconnection and one HTTP 503. Both wave hashes matched
and no unaffected chunk was fetched twice.

One fresh desktop SwiftShader run per variant, worker first, using the
same delayed scheduling policy at 40 Mbps and 40 ms simulated latency.
The same transition tick, squad count, overlapping combat checkpoints,
163 audio slices, source parameters and three setup steps passed.

| Mode | Start game s | Pack lead s | Wave-one combat p95 ms | Worst held ms | Resume ms |
| --- | ---: | ---: | ---: | ---: | ---: |
| Worker | 10.10 | 141.68 | 454.1 | 524.3 | 1711.7 |
| Main | 10.12 | 124.60 | 405.7 | 465.0 | 1394.0 |

Both packs were ready well before the gate. This single pair did not
show an overall game improvement and cannot separate host drift from
a worker effect. Keep the shipping loader unchanged. Investigate the
mount and Hive resource loading next. No physical phone measurements.
