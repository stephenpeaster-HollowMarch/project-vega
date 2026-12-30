# Progressive PCK diagnostic

Run only on a disposable Web stage. Do not ship this fixture. Follow the
stage preparation in README.md through compression and reimport using
the b0ee8be shader described in MEMORY.md. Use a fresh destination.

```bash
set -eu
t=tools/control-cost
export CHROMIUM=/usr/bin/chromium CPU_RATE=1 AUDIO_PROBE=observe
unset LOCAL_ONLY MEMORY_RUN TRACE_RUN DETACHED
SPLIT_PROBE=1 bash "$t/export.sh" "$d"
s=$(mktemp -d "$d/build/split.XXXXXX")/web
python3 "$t/split.py" "$d/build/web" "$s"
for run in normal1 base1 base2 normal2 late; do
  mode=${run%[12]}
  root="$s"
  if [[ "$mode" == base ]]; then
    mode=""
    root="$d/build/web"
  fi
  SPLIT_RUN="$mode" node "$t/run.cjs" "$root" >"build/p-$run.json" 2>"build/p-$run.log"
done
python3 "$t/split_report.py" build/p-{base1,base2,normal1,normal2,late}.json
```

## Scope and gates

The packer partitions the existing unencrypted v4 directory. It preserves
asset bytes, paths, metadata and import remaps, rereads each output and
checks the partition against the original. Both commanders and both
cabinet idles remain available. Five sword films are needed for the
first boss, six arcade reels for a defeat, and two hip sheets for the
post-boss poses. They can arrive after movement on this opening route.
The driver requests them sequentially after the first observed movement,
copies each to temporary browser storage, and times the Godot mount
separately. It checks each newly available path. These timings exclude
future decoding, GPU uploads and garbage collection.

The normal deadline is 20 simulation seconds after movement. The late
test deliberately shortens it to one second on the same network.
The fixture holds the main physics loop until all mounts complete and
checks that simulation time advances again. This is a diagnostic gate
only. It does not pause every subsystem, handle a permanent outage, or
cover early failure, shortcuts, replay, or resumed sessions. Browser
tests end after mount or recovery, before boss combat.

## Remaining work before integration

- Group assets by earliest possible consumer, including shortcuts and
  defeat. Start prefetch immediately after control becomes available
  even for stationary players. Use a versioned manifest and verify each
  download before mounting. Retry missing parts with an explicit timeout.
- Keep the queen, hive, thresher, drum and shared turn sheet in the
  initial pack for this experiment. The bridge constructs these resources
  eagerly and exercises them during warmup. Move the wave-specific
  constructors and warmup calls behind readiness checks before splitting
  their dependencies. Keep shared materials resident.
- Test wave jumps, both heroes, all film paths, interrupted requests,
  complete campaigns, frame intervals and peak memory on phones. Preserve
  the existing transition until the next wave is ready. Keep the stock
  export available until all parity checks pass.

## Opening-route measurements

Desktop Chromium with SwiftShader, 270×480, simulated 40 Mbps and 40 ms
latency, fresh process per trial. Same instrumented export, normal CPU
speed, active audio mode. Two cold trials per variant, one forced miss.

| Variant | Initial compressed PCK bytes | First movement (s) | All mounted after movement (s) | Max copy / mount (ms) |
|---|---:|---:|---:|---:|
| Whole 1 | 113,416,981 | 44.95 | — | — |
| Whole 2 | 113,416,981 | 42.25 | — | — |
| Split 1 | 83,108,900 | 36.90 | 10.03 | 2.5 / 0.7 |
| Split 2 | 83,108,900 | 38.80 | 10.64 | 2.4 / 1.0 |
| Forced miss | 83,108,900 | 38.17 | 10.13 | 2.4 / 2.2 |

Initial pack bytes fell 26.72%. The remaining files transferred
30,346,733 bytes, increasing total compressed pack payload by 38,652
bytes before request overhead. Mean movement arrived 5.75 seconds earlier
and the cabinet accepted coins 5.87 seconds earlier. Neither normal run
hit the gate. The forced miss held simulation for 8.75 seconds and
recovered. This small sample measures startup and synchronous costs.
It cannot establish frame smoothness or performance on a physical phone.
