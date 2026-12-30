# Hive loading before the wave transition

Local diagnostic only. Use the disposable Godot 4.7.2 stage and
build/profile.cjs described in [the combined probe](../music-ready/COMBINED.md).
The source stage stays intact. Use an absolute path for out, a fresh log
directory and at least 1 GiB of temporary space. Run from the repository root.

```bash
set -eu
out=$(mktemp -d)/trial
bash tools/hive-warm/build.sh "$d" "$out"
bash tools/hive-warm/run.sh "$out/retained" build/warm-check
python3 tools/hive-warm/results.py build/warm-check
```

The same instrumented export runs on both sides. Both start frame-paced
downloads at game second ten. Warm mounts the second pack after game
second 15 as soon as it is ready, then requests and retrieves the Hive
texture and script on four separate post-draw callbacks. Cold mounts at
the gate as usual. The Queen and Hive constructors stay at the gate.
The loader remembers the early copy to prevent a second fetch. The gate
reports no pending buffer after an early mount, so the report verifies
the earlier copy, exact resource identity in the live Hive, and one fetch.
An incomplete warm-up fails validation. This experiment does not support
restarting mid-transfer.

The pilot reaches wave two in four fresh Chromium processes with
SwiftShader at 270×480, 40 Mbps simulated download, 40 ms latency and
CPU rate 1. The verifier checks transition tick, recruit count, overlapping
enemy and squad checkpoints, audio properties, all 163 boss audio slices
and the three gate steps. Work after a draw is part of the following gap.
Request duration is direct elapsed time inside the API call. Frame gaps
include unrelated processing. Resume includes the intended knockout hold.

## Results in milliseconds

| Run | Early mount | Texture request | Script request | Queen + Hive setup | Combat p95 | Worst held frame | Resume |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Warm 1 | 84.8 | 73.5 | 100.2 | 68.2 | 398.4 | 429.3 | 1664.3 |
| Cold 1 | — | — | — | 147.0 | 411.9 | 444.3 | 1332.0 |
| Cold 2 | — | — | — | 185.2 | 435.0 | 585.6 | 1918.5 |
| Warm 2 | 20.0 | 77.5 | 51.7 | 83.9 | 488.4 | 544.9 | 1634.8 |

The export has thread support disabled. Both early runs reused the exact
resources, but load_threaded_request occupied the calling thread for
51.7–100.2 ms per request while retrieval took only 0.1–0.5 ms. The
constructor step fell by 78.8 and 101.3 ms. Combat p95 and total resume
each changed direction between pairs. Keep this work out of active combat
in the single-threaded Web build. Consider a noninteractive loading window
or a separately tested threaded export. These are software-rendered desktop
measurements and cannot establish physical phone performance.
