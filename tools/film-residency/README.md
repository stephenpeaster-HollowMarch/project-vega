# Commander sheet residency after swaps

This isolated Web test uses the production film scripts, compressed
sheets, frame data, material and lighting include from 307c030. It never
patches game files. The only altered files are copies inside a disposable
stage. Do not ship its export. The same geometry, poses and camera are
used across trials. No physical phone or full-game frame rates are inferred.

Run from repository root with Git, GNU patch, Godot 4.7.2 plus Web templates,
Python 3, Chromium and Node with Playwright installed.

```bash
set -eu
d=$(bash tools/film-residency/stage.sh)
bash tools/film-residency/export.sh "$d"
out=$(mktemp -d build/times.XXXXXX)
export CHROMIUM=/usr/bin/chromium CPU_RATE=4
for trial in stock1 release1 evict1 evict2 release2 stock2; do
  FILM_MODE=${trial%?} node tools/film-residency/run.cjs "$d/build/web" >"$out/$trial.log"
done
python3 tools/film-residency/report.py "$out"
```

The route covers both commanders, unarmed swaps, weapon pickup, loading
before a victory, leaving the last victory directly for a retry, switching
heroes, finishing a celebration, and interrupting one by moving. In each
fresh launch the test renders 25 states and compares full viewport hashes
with the first stock launch. It checks ResourceLoader cache entries and
Godot texture memory three frames after readback. The sampled maximum
excludes transient spikes during the swap. Absolute texture memory includes
the test viewport. It is separate from process memory.

* **Stock** uses the original film class and toggles parent visibility.
* **Release** clears the hidden commander's unarmed and celebration
  references and their material binding. It also drops a previously
  displayed celebration when changing pages, keeping pending preloads.
* **Evict** additionally clears both hidden combat sheets.

The candidate patch applies only to the pinned source. The test runs the
extracted visibility block, not the entire bridge scene. Submission time
includes synchronous loads and material updates. Readback time includes
submission, waiting for post-draw and forcing the frame into CPU memory.

## Results

Six fresh Chromium SwiftShader launches at 270×480 and 4× CPU throttling.
All 25 viewport hashes matched across all six runs. Memory in MiB was
identical between repeats. Times are submission ms for the two launches.

| Strategy | Sampled peak | After switching away from Nyx victory | Vega unarmed return | Nyx next celebration preload |
|---|---:|---:|---:|---:|
| Stock | 54.65 | 54.65 | 0.8 / 1.3 | 0.7 / 0.7 |
| Release | 46.27 | 36.25 | 233 / 184 | 712 / 822 |
| Evict | 30.25 | 21.17 | 1924 / 1647 | 939 / 1086 |

The 18.40 MiB saving after the victory swap is temporary. The peak
reduction for Release is 8.38 MiB. Retain the stock policy because both
alternatives introduce long synchronous reloads. The next useful test
is to separate transcoding from upload on a cold entry and determine
whether preparation can finish before the player needs the sheet.

## Browser submission trace

After the stock runs above, use the same export and environment.

```bash
for trial in 1 2; do
  TRACE_UPLOAD=1 FILM_MODE=stock node tools/film-residency/run.cjs "$d/build/web" >"$out/trace$trial.log"
done
python3 tools/film-residency/uploads.py "$out"
```

The trace groups WebGL calls between successive sample logs. The first
group includes engine startup. The check counts only compressed uploads,
requiring one full 12-level BPTC chain per newly cached sheet. Both 4×
SwiftShader runs matched all 25 stock hashes, cache lists and memory counts.

| Operation | Synchronous submission ms | Inside compressed WebGL calls ms |
|---|---:|---:|
| Vega first combat pair | 1338.9 / 1370.5 | 38.6 / 28.2 |
| Nyx first combat pair | 1399.7 / 968.6 | 49.0 / 19.5 |
| Vega victory preload | 796.7 / 671.7 | 5.0 / 6.1 |
| Nyx victory preload | 749.3 / 878.5 | 4.6 / 5.1 |
| Vega unarmed after retry | 220.5 / 203.8 | 0.5 / 1.9 |

These are wall times around browser calls, including any blocking inside
them. Asynchronous GPU work can continue afterward. The remaining time
includes Godot resource loading, Basis conversion and material setup.
This trace alone cannot assign it all to transcoding. Prioritize avoiding
repeat loads over optimizing the WebGL call count. The unarmed sheet
leaves cache on weapon pickup and returns at step 8, making a bounded
single-sheet retry cache worth testing against its memory cost.

## Single unarmed sheet cache

Re-export the stage with the current check.gd. Use the same settings as
above, with a separate output directory and no tracing.

```bash
retry=$(mktemp -d build/retry.XXXXXX)
for trial in stock1 retry_cache1 retry_cache2 stock2; do
  FILM_MODE=${trial%?} node tools/film-residency/run.cjs "$d/build/web" >"$retry/$trial.log"
done
python3 tools/film-residency/retry.py "$retry"
```

The probe keeps a strong reference to the last unarmed texture after
posing. The next unarmed commander replaces that reference. Godot can
satisfy the same path from cache after pickup without changing film state.
All 25 viewport hashes matched in four fresh 4× launches. Sampled peak
rose from 54.65 to 58.17 MiB. Vega's first unarmed frame after retry took
244.6 / 216.1 ms to submit on stock and 0.8 / 0.2 ms cached. Through
readback it took 389.8 / 331.3 ms versus 30.6 / 42.7 ms. These are isolated
pose costs. Check the whole retry and memory on device before rollout.

## First use of combat sheets

Re-export with the updated variant script. The eager route uses the stock
class. The lazy route loads each page only on its first pose, in a copy
under the disposable stage. Both use the same compressed assets. The
filming scripts and commander assets in this test are unchanged on 078fecc.

```bash
scene=$(mktemp -d build/scene.XXXXXX)
for trial in eager1 lazy1 lazy2 eager2; do
  FILM_MODE=${trial%?} node tools/film-residency/run.cjs "$d/build/web" >"$scene/$trial.log"
done
python3 tools/film-residency/scene.py "$scene"
```

The test begins unarmed as Vega, picks up the weapon, hops and takes
damage. Nyx starts armed and takes a hit before hopping. Swaps, a fall
and a win exercise reuse. Each step checks the expected cached resources
and compares the complete frame hash with the first eager run.

Four fresh 4× Chromium SwiftShader launches matched all ten poses. Times
below are synchronous pose submission in ms, excluding frame readback.

| Step | Eager | Lazy |
|---|---:|---:|
| Vega unarmed | 1596 / 1685 | 341 / 388 |
| Vega pickup | 6.9 / 2.6 | 667 / 974 |
| Vega first hop | 9.9 / 18.4 | 740 / 690 |
| Nyx armed | 964 / 1029 | 406 / 557 |
| Nyx first hit | 0.8 / 0.0 | 566 / 591 |

Initial texture memory fell from 24.70 to 8.67 MiB, but both reached
36.25 MiB on the first Nyx hit. Keep the production loader. Loading
on demand moves stalls to player actions, including an unpredictable
damage reaction. Any staged preparation must finish before those actions.

## Pretranscoded Vega pages on BC7-capable WebGL2

Use a fresh disposable stage. Capture the exact compressed mip chains the browser
uploads, then time a second export containing both paths. The capture hook only
runs during setup. Do not use export.sh after blocks.py as it replaces the probe.
Keep all generated bytes in the disposable directory.

```bash
set -eu
d=$(bash tools/film-residency/stage.sh)
t=tools/film-residency
bash "$t/export.sh" "$d"
export CHROMIUM=/usr/bin/chromium CPU_RATE=4
CAPTURE_DIR="$d/stage" CPU_RATE=1 FILM_MODE=stock node "$t/run.cjs" "$d/build/web"
python3 "$t/blocks.py" "$d"
godot --headless --path "$d" --export-release Web >"$d/blocks.log" 2>&1
if grep ERROR "$d/blocks.log"; then exit 1; fi
for i in stock1 blocks1 blocks2 stock2; do
  FILM_MODE=${i%?} node "$t/run.cjs" "$d/build/web" >"$d/$i.bc.log"
done
python3 "$t/compare_blocks.py" "$d"/{stock1,blocks1,blocks2,stock2}.bc.log
```

This isolates CPU work after the package has loaded. Both modes download the
same deliberately oversized pack. Timings include file reads, construction
and submission of both Vega pages plus the first pose. The second timing
includes a forced framebuffer readback. Neither measures end-to-end startup.
Nyx, bare and hip pages retain their original loaders. BC7 uploads require
EXT_texture_compression_bptc. This test explicitly fails on other formats.

Chromium at 4× CPU throttling on the isolated 307c030 scene gave the
following first-pose measurements in milliseconds.

| Trial | Submit | Through readback |
| --- | ---: | ---: |
| Basis 1 | 1410.1 | 1741.2 |
| BC7 1 | 130.0 | 359.2 |
| BC7 2 | 71.8 | 391.0 |
| Basis 2 | 1203.0 | 1489.6 |

All 25 viewport hashes (nine distinct) and corresponding renderer texture
memory samples agreed. Raw pair size rises from 7,445,668 to 16,806,848
bytes. Separately gzipped at level six the pair goes from 7,447,501 to
7,232,327 bytes. Actual transfer, decompression and peak WASM memory still
need measurement. Keep this out of production pending a capability-selected
payload test with a portable fallback and a physical phone check. Shipping
both representations to each client defeats the transfer comparison.

### Separate compressed packages and cold navigation

Run the setup above through blocks.py, then use a fresh output directory.
The two copies retain all other heroes and the same measurement script.
The stock export omits the raw BC7 pages. The alternate omits the two
corresponding PNG sources and their import metadata.

```bash
bash "$t/transfer.sh" "$d" "$d-pair"
node "$t/transfer.cjs" "$d-pair"
```

Each trial starts a new Chromium process. A WebGL2 extension check on a
blank page selects BC7 when available. Control trials force the portable
path on the same hardware. The runner requires BC7 support for the paired
comparison. It checks one downloaded PCK against its encoded and decoded
sizes, then compares the initial idle frame hash and renderer texture
memory across four launches. The earlier 25-frame check covers later poses.

The test serves precompressed JS, WASM and PCK on loopback. Chromium
emulates 40 Mbps downstream, 40 ms latency and 4× CPU slowdown.
Times start at navigation after capability selection. The first sample
includes GPU readback, three additional frames and logging overhead.
Memory is the largest observed WebAssembly linear buffer through that
sample, excluding browser allocations, JS copies, GPU and process RSS.

| Package | PCK gzip bytes | PCK decoded bytes | WASM bytes | Navigation to sample (s) |
| --- | ---: | ---: | ---: | ---: |
| Basis | 27,662,150 | 27,682,536 | 58,064,896 | 16.794 / 16.229 |
| BC7 | 27,475,658 | 37,042,968 | 48,365,568 | 14.210 / 13.945 |

The two-run means differ by 2.43 s. Texture memory was 22,194,563 bytes
for all trials. The larger decoded pack may still cost browser memory
outside WASM. Before shipping, test a mobile-native format selected on
actual phone hardware, measure total resident memory and confirm gzip
delivery. This isolated test provides no physical device or full-game result.

### Browser memory and portable uploads

On Linux with permission to read the test browser's smaps_rollup, reuse
the two directories from transfer.sh. Run the trials separately.

```bash
RESIDENT=1 node "$t/transfer.cjs" "$d-pair"
MASK_ONLY=1 node "$t/transfer.cjs" "$d-pair"
```

RESIDENT samples processes listed by Chromium's SystemInfo.getProcessInfo
before navigation through the first idle sample, waiting 200 ms between
polls. Each poll sums resident set size (RSS, shared pages counted in each
process) and proportional set size (PSS, shared pages apportioned).
Peaks are sampled independently. This can miss short allocations and
excludes processes outside that list. SwiftShader puts rendering work on
the host CPU. These numbers cannot predict physical phone memory.

MASK_ONLY hides BPTC and S3TC extensions in both the package selector
and Godot WebGL2 context. It checks the stock download and traces the
actual top mip uploads. Here both pages used ASTC 4×4 (0x93b0).
The idle hash was 2611684470 versus 3436350169 for BC7. Compare future
ASTC candidates to stock ASTC on the same renderer. Changing compression
formats can change pixels even with identical texture memory.

| Trial | Complete polls | Peak RSS KiB | Peak PSS KiB |
| --- | ---: | ---: | ---: |
| Basis 1 | 72 | 862296 | 624351 |
| BC7 1 | 69 | 870144 | 632471 |
| BC7 2 | 63 | 883224 | 639077 |
| Basis 2 | 75 | 861376 | 624007 |

Both paths uploaded BC7 and matched first-frame hash and texture bytes.
Mean sampled peak PSS increased by 11.3 MiB for preconverted pages despite
the smaller WASM heap. With only two samples per variant this is a warning
to investigate the decoded pack lifetime before integration. The first
launch overlapped a separate browser check during early loading.

### Compress each BC7 page inside the package

Use the same post-blocks.py staging directory. This variant requires the
Zstandard CLI. It compresses each captured mip chain at level 12 and
checks the round trip byte for byte before exporting. The test loader
decompresses one page at a time using Godot's fixed-size Zstandard decode.
The portable path still loads its Basis pages. Both packages use gzip on
the wire as before.

```bash
pair="$d-zstd"
ZSTD_PAGES=1 bash "$t/transfer.sh" "$d" "$pair"
RESIDENT=1 node "$t/transfer.cjs" "$pair" >"$pair/cold.log"
python3 "$t/transfer_report.py" <"$pair/cold.log"
for i in stock1 blocks1 blocks2 stock2; do
  CPU_RATE=1 FILM_MODE=${i%?} node "$t/run.cjs" "$pair/${i%?}/build/web" >"$pair/$i.log"
done
python3 "$t/compare_blocks.py" "$pair"/{stock1,blocks1,blocks2,stock2}.log
```

The summary reports candidate minus stock, pairing the first two launches
and the last two in reverse order. The separate unthrottled sequence checks
frame parity only. Do not mix its timings into the cold launch report.

| Cold launch metric | Basis mean | BC7 + Zstd mean | Pair 1 change | Pair 2 change |
| --- | ---: | ---: | ---: | ---: |
| Navigation to sample (s) | 14.51 | 13.81 | −0.29 | −1.11 |
| First pose submission (ms) | 1375.30 | 371.55 | −1051.70 | −955.80 |
| PCK gzip (MiB) | 26.38 | 25.80 | −0.58 | −0.58 |
| Decoded PCK (MiB) | 26.40 | 25.82 | −0.58 | −0.58 |
| WASM high water (MiB) | 55.38 | 55.44 | +0.06 | +0.06 |
| Peak PSS (MiB) | 611.37 | 602.14 | −8.41 | −10.04 |

Both pairs avoided the earlier browser memory increase. The two paired
measurements do not establish a general speedup for physical devices.
Check a separately captured ASTC variant against its own stock baseline
before considering mobile use. Keep the generic Basis package available.
All 25 frame hashes and texture memory readings matched in all four parity runs.
