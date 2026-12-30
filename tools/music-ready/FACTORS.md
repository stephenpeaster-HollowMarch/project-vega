# Isolating opening work

Use the disposable stage and build/profile.cjs from COMBINED.md with
the same Linux, Godot and Playwright environment. The temporary probe
only runs through game second 32. Never deploy this fixture.

```bash
set -eu
out=$(mktemp -d "$d/build/opening.XXXXXX")/run
bash tools/music-ready/opening.sh "$d" "$out"
patch -o build/factors.cjs build/profile.cjs <tools/music-ready/factors.patch
bash tools/music-ready/factors.sh "$out" build/factors
python3 tools/music-ready/factors.py build/factors
```

Eight fresh desktop Chromium launches, SwiftShader 270×480, CPU rate 1,
40 Mbps simulated download and 40 ms latency. Each used the same
94,986,812-byte compressed opening pack. No PSS sampling. The four modes
ran in table order then reversed. All start the same battle music and
keep ability registration on first charge. The audio switch controls
only the 163 incremental boss mixes. The pack switch controls fetch,
assembly and inflation of the 13,209,335-byte second-wave pack, with no
mount in this window. Both switches are set before page scripts run.

All trials matched audio source properties and enemy and recruit counts
at overlapping game ticks. Each had 215 sampled frames with a tick,
active enemies and no hold before second 32. Values below are p95
post-draw gaps in ms. Wall time is from first recorded frame to the
first frame at or after game second 32.

| Work enabled | Forward p95 | Reverse p95 | Forward wall seconds | Reverse wall seconds |
| --- | ---: | ---: | ---: | ---: |
| Neither | 401.1 | 520.0 | 61.3 | 75.7 |
| Audio | 354.6 | 585.8 | 58.3 | 86.9 |
| Both | 585.5 | 656.3 | 81.5 | 79.2 |
| Pack | 630.2 | 583.6 | 78.5 | 77.5 |

Average the two within-order differences for each switch, holding
the other switch fixed. Pack-enabled p95 rose 230.0 and 67.1 ms.
Between-callback p95 rose 164.1 and 59.7 ms. Wall time changed by
+20.2 and −3.0 seconds. The boss mix contrast changed sign at −45.6
and +69.2 ms. The per-slice p95 was 6.9–13.3 ms. Separate percentiles
are not additive. There is no stable estimate of elapsed-time gain.

Prioritize isolating network scheduling from main-thread assembly and
inflation. Compare a browser worker transfer against the existing loader
with identical bytes, deadlines and retry behavior. Recheck on physical
hardware. Two trials per mode cannot exclude host drift, and browser
network emulation and software rendering may affect frame scheduling.
