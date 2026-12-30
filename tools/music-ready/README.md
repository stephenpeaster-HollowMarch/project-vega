# Opt-in Web music preparation

This candidate targets the single-thread Godot 4.7.2 release loader.
Cherry-pick the candidate alone. Default exports retain stock behavior.
For a disposable local integration build run
`python3 tools/music-ready/loader.py index.js index.ready.js` in the
appropriate paths, then serve the generated JS in place of index.js
with matching compression and length. Do not deploy the test harness.
The generator rejects unfamiliar engine code and existing output files.

Only the opt-in loader enables registration during sound setup. All five
music players retain their original assets, loop settings, buses and
playback path. Long samples share their registered buffer across fresh
sources. The direct channel copy also removes an intermediate allocation
during sample registration. As in the earlier copy test this assumes
non-shared Wasm memory, synchronous copying and immutable long buffers.

## Timing evidence

One corrected cold launch per loader in desktop Chromium SwiftShader
270×480, local gzip, normal CPU speed, Web Audio running. Same Easy
Vega pilot through the first boss track, followed by a scripted call
to play_again two simulation seconds later. Both retries had 280 recruits
immediately before reset. Values are milliseconds.

| Interval | Stock | Prepared |
|---|---:|---:|
| Sound setup | 56.5 | 1016.9 |
| Menu built to coin ready | 6199.1 | 7819.6 |
| Navigation to coin ready | 12088.6 | 14292.2 |
| Battle play call / request to source | 698.3 / 1381.5 | 1.5 / 933.8 |
| Boss play call / request to source | 910.1 / 956.0 | 1.1 / 21.6 |
| Retry battle play call / request to source | 224.4 / 241.1 | 1.3 / 13.3 |

The measured setup increase was 960 ms. Navigation also includes
transfer, compilation and rendering noise. Source timing ends at Web
Audio start, not speaker output. The first battle still waited 934 ms
for the browser source. Do not infer an equivalent FPS gain.

In separate correctness launches all five tracks played twice with
matching 20 stereo channel digests, frame lengths, rates and source
loop properties. Each prepared track was registered before its first
play call. The four additional stereo float buffers represent about
86.3 MiB of earlier sample data at 44.1 kHz. This is a size estimate.
Measure process peaks, interruption, pause, loop seams and phone
performance before enabling. Keep stock on unsupported loaders.

## Reproduction

Use the full codex/music-ready branch for testing. The profiler-only
parent fc622c4 supplies the harness hooks. Prepare a fresh disposable
stage per tools/control-cost/MEMORY.md with the b0ee8be shader.
The probe replaces staged sound.gd from this checkout and restores it.
Earlier exploratory timing runs that could associate effects with
music starts were excluded. This probe checks the expected duration
of each track before attributing a source.

```bash
set -eu
t=tools/control-cost
export CHROMIUM=/usr/bin/chromium TRACE_RUN=1 AUDIO_PROBE=observe CPU_RATE=1 LOCAL_ONLY=1
unset MEMORY_RUN
for kind in verified channels; do
  if [[ "$kind" == channels ]]; then export CHECK_CHANNELS=1; else unset CHECK_CHANNELS; fi
  MUSIC_RUN=1 bash "$t/export.sh" "$d"
  web="$d/build/web"
  js=$(mktemp -d "$d/build/copy.XXXXXX")/loader.js
  python3 tools/music-ready/loader.py "$web/index.js" "$js"
  gzip -6nc "$js" >"$web/index.ready.js.gz"
  for mode in stock ready; do
    MUSIC_RUN="$mode" node "$t/run.cjs" "$web" >build/$kind-$mode.jsonl 2>build/$kind-$mode.log
  done
done
python3 tools/music-ready/report.py build
```
