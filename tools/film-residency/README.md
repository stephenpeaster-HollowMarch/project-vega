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
