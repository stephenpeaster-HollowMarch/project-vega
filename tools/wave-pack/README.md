# Wave pack experiment

Disposable Godot 4.7 Web benchmark only. No change to the shipping export.
Use the game at b0ee8be with tools/control-cost from c3dc3dd (see its
MEMORY.md and README.md for stage preparation and dependencies). The
commands below start after compression and reimport, with d pointing to
that temporary build/bridge.XXXXXX directory. Use Node 24 and Playwright.

```bash
set -eu
t=tools/wave-pack
node "$t/test.cjs"
export CHROMIUM=/usr/bin/chromium CPU_RATE=1
unset LOCAL_ONLY MEMORY_RUN SPLIT_PROBE AUDIO_PROBE DETACHED
out=$(mktemp -d)/web
bash "$t/build.sh" "$d" "$out"
node "$t/recovery.cjs" "$out/split"
logs=$(mktemp -d)
for label in normal late stock1 split1 split2 stock2; do
  dir=split
  mode=opening
  case "$label" in
    stock*) dir=stock ;;
    normal|late) mode=$label ;;
  esac
  node "$t/run.cjs" "$out/$dir" "$mode" >"$logs/wave-$label.jsonl" 2>"$logs/wave-$label.log"
done
python3 "$t/report.py" "$logs"
```

## How it works

The baseline and candidate use the same instrumentation and pilot.
Only the second export defers Queen/Hive and Thresher/Yard construction
and omits their startup warmup. Keep both commanders, early defeat assets
and sword films available from startup. Move the two hip sheets to the
Queen pack. Check the exact imported file counts and re-read each new
Godot v4 directory, comparing metadata and contents to the patched export.

Start fetching at coin-ready. Allow 12 parallel 256 KiB chunks outside
combat. Once play starts, finish any outstanding batch and request one
chunk at a time with a 200 ms gap. Inflate one pack ahead. Copy to the
engine filesystem and mount only on the wave change. Begin the third
wave download after preparing the second. The late trial suppresses both
prefetches until the respective stage change. Physics waits for readiness.
The browser exposes window.wavePacks.status for inspection. Progress
counts compressed bytes, so 100% can precede inflation and construction.

## Limits

Loopback Chromium with SwiftShader at 270×480, 40 ms simulated latency
and 5 MB/s download, CPU rate 1. No phone measurements. The pilot runs
Vega on Easy from the beginning. The movement marker checks rightward
input during the pilot. Timing starts at navigation. Texture samples are
Godot counters only and exclude JS buffers, filesystem and process memory.
Wave times come from game ticks. Gate durations use Playwright console
receipt times and can include scheduling jitter.

Do not deploy this probe. A failed download during a wait can leave the
simulation held indefinitely. The Node check confirms a failed response
cannot reach the filesystem. Recovery, cache invalidation, direct stage
starts, restart handling, both commanders on devices and memory pressure
still need verification before integration. The synchronous model and
sheet setup remains on the critical path even when all bytes arrive early.

## Observations

Compressed opening PCK fell from 113,417,978 to 94,984,243 bytes
(16.25%). The two later packs transfer 13,209,335 and 5,259,396 bytes.
The total increases by 34,996 bytes before HTTP overhead. This moves
work off startup without reducing whole-campaign traffic.

| Trial | Wave | Fetch ready relative to gate, ms | Gate to done, ms | FS copy, ms | Mount, ms | Models, ms | Sheet preparation, ms |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Prefetched | 2 | −113606 | 379 | 52.5 | 1.6 | 151.0 | 169.4 |
| Prefetched | 3 | −99661 | 519 | 3.4 | 0.8 | 322.1 | 176.5 |
| Withheld | 2 | +5676 | 6027 | 32.4 | 0.6 | 159.6 | 156.3 |
| Withheld | 3 | +2370 | 2771 | 2.4 | 0.6 | 197.2 | 198.4 |

A previous serial trial (set width to 1 throughout loader.js) took
30,054 and 12,966 ms at the two withheld gates. Both final trials
entered waves 2 and 3 at ticks 6348 and 11129 with 256 and 268 recruits
respectively and won at game time 283.383 s with 278 recruits. Sampled
texture peaks were 311.50, 346.34 and 375.30 MiB on both routes.
These are single campaign observations. Next measure spreading model
and sheet preparation over separate noncombat frames while keeping the
physics hold until both are ready.

Cold navigation to movement in stock/split/split/stock order was
46.803, 39.611, 41.750 and 50.105 seconds. The split averaged 7.774 s
earlier across two starts per variant. Repeat on physical hardware
before projecting any benefit to players. Apply only the wave-pack
commit and copy the control-cost tools as described above to avoid
changing the baseline shader.

## Interrupted transfers

The loader retries a failed chunk twice with 250 and 500 ms backoff for
network errors, timeouts, short bodies, HTTP 408/429 and server errors.
Other HTTP errors end the attempt immediately. A failed batch settles
before recovery can start. An online event or window.wavePacks.retry()
resumes missing chunks only. A failed inflation invalidates all chunks.
A permanent failure still holds the diagnostic until recovery is triggered.

The Chromium recovery check uses intercepted local requests and a mock
filesystem sink. Three dropped requests for the second chunk of wave 2
followed by a simulated online event, plus one HTTP 503 for wave 3,
produced both original decompressed pack digests. All 70 unaffected
chunks were requested once. This checks transfer and inflation only.
The campaign timings above predate the retry changes.
