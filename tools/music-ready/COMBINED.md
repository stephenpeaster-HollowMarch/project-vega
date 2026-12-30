# Combined Web campaign benchmark

Use a disposable Godot 4.7.2 stage as in PACED.md with the b0ee8be
shader. Fetch the codex/wave-pack and codex/transition-trace branches
to have 4dbc273 and f7e9f11 available locally. Both exports include
the Easy Vega pilot, frame instrumentation and audio timing hooks.
Only the combined diagnostic enables paced sample preparation, split
pack downloads, deferred boss construction and celebration sheet reuse.
The stage source files are restored on exit. Do not deploy either build.

```bash
set -eu
export CHROMIUM=/usr/bin/chromium CPU_RATE=1
unset LOCAL_ONLY
out=$(mktemp -d "$d/build/profile.XXXXXX")/trial
bash tools/music-ready/combined.sh "$d" "$out"
mkdir build/combo
patch -o build/profile.cjs "$out/tools/wave-pack/run.cjs" <tools/music-ready/profile.patch
for label in stock1 combined1 combined2 stock2 combined stock; do
  dir=${label%[12]}
  mode=$dir
  if [[ "$label" != "$dir" ]]; then mode=opening; fi
  node build/profile.cjs "$out/$dir" "$mode" >build/combo/$label.jsonl 2>build/combo/$label.log
done
python3 tools/music-ready/combined.py build/combo
```

Fresh Chromium processes, SwiftShader at 270×480, simulated 40 Mbps
download and 40 ms latency over loopback, running Web Audio. Cold tests
use a right-arrow press and the first movement marker. Full runs use the
same pilot without extra input. PSS sums the browser process group at
500 ms intervals and can miss brief peaks. Frame gaps include rendering
and diagnostic overhead. Wave entry is the first post-draw sample with
the new stage number. Gate time measures from the JS boundary request
to completion of mount and initialization. The intervals overlap.

## Cold starts

| Build | Initial gzip PCK bytes | First movement 1 / 2, seconds | Mean seconds |
| --- | ---: | ---: | ---: |
| Stock | 113,420,006 | 47.499 / 50.642 | 49.070 |
| Combined | 94,986,497 | 40.730 / 41.344 | 41.037 |

Later packs add 13,209,335 and 5,259,396 bytes. The initial download
saves 18,433,509 bytes and total PCK traffic rises by 35,222 bytes.

## Full campaign

One run per build, combined first. Both reached waves 2 and 3 at ticks
6348 and 11129 with 256 and 268 recruits and won at tick 17003 with
278 recruits. Audio source order, channel counts, rates, lengths and
loop properties matched. This run did not repeat the isolated PCM checks.

| Measurement | Stock | Combined |
| --- | ---: | ---: |
| Peak sampled browser PSS MiB | 2561.8 | 2415.9 |
| PSS samples | 885 | 923 |
| First battle play / source ms | 671.8 / 1117.7 | 1.3 / 964.4 |
| First Overdrive play / source ms | 45.2 / 161.0 | 1.5 / 121.4 |
| First boss play / source ms | 972.1 / 990.1 | 1.0 / 28.7 |
| All frame gaps p50 / p95 / max ms | 167.2 / 283.7 / 1673.4 | 175.0 / 324.7 / 1562.9 |
| Wave 1 p95 ms | 335.5 | 310.4 |
| Wave 2 p95 ms | 260.6 | 326.4 |
| Wave 3 p95 ms | 275.2 | 329.0 |
| Frame gaps above one second | 2 | 3 |
| Wave 2 entry gap / script ms | 360.4 / 225.9 | 699.2 / 510.9 |
| Wave 3 entry gap / script ms | 352.7 / 190.6 | 597.6 / 411.1 |

Keep stock. The combined build still spent 417 and 237 ms at the two
gates despite 125.7 and 115.9 seconds of download headroom. Model setup
took 160.5 and 235.5 ms. Sheet setup took 216.3 and 0.1 ms. Separate
construction and sheet work across noncombat frames before testing on a
phone. Repeat in reverse order to check the later-wave p95 regression.
The two gates alone cannot explain the p95 change. At game time 179.72
the combined run spent 971.2 of 1045.2 ms between frames. Profile that
interval separately. These software-rendered timings cannot predict
hardware FPS or device memory.
