# Optional Vega texture residency and pickup bar cost

From the repository root with Godot 4.7.2, Chromium, Playwright and Git
object 4c464cf available, run the commands below. Use the directory printed
at startup. The fixture is disposable. No project feature flags change.

```bash
CHROMIUM=/usr/bin/chromium bash tools/stance-cost/build.sh
python3 tools/stance-cost/pack.py build/stance.XXXXXX/build/web/index.pck
python3 tools/stance-cost/results.py build/stance.XXXXXX/build/results.jsonl
```

This isolates two optional sheets using the default lossless import.
The normal build excludes them. No fall sheet or Basis compression is
included. The six PCK entries for stance and run total 3,329,257 bytes
including JSON and import metadata. Gzip of the concatenated payloads
is 3,322,076 bytes, excluding the PCK index, alignment and container.

Two fresh Chromium pages load each texture when displayed. Two others
load both earlier without drawing, hold references and fetch them again
when displayed. Order is lazy, early, early, lazy. A Sprite2D forces the
first visible use, isolating textures from hero shader and battle costs.
The early phase models title preloading after PCK mount. Menu startup,
network delay, metadata parsing and pose selection are excluded.

The separate bar test calls the stock Signs.bar method for 0, 6 or 24
instances using fixed inputs. Both directions run on each page with four
settle and twelve measured frames per count. It excludes item visibility
selection, captions and combat. All tests use 270×480 Chromium SwiftShader
and a 4× CPU throttle. Frame intervals include scheduling. They cannot
predict actual phone frame rates.

## Results

Medians in milliseconds, two pages per loading strategy. Through draw
includes the synchronous load and ends at the first post-draw callback.
The title rows measure a hidden load through that callback.

| Sheet | Phase | Load | Through draw | Added texture MiB |
|---|---|---:|---:|---:|
| Stance | Lazy | 190.75 | 362.90 | 1.898 |
| Run | Lazy | 2783.55 | 3130.85 | 30.833 |
| Stance | Title | 161.20 | 206.05 | 1.898 |
| Run | Title | 2486.35 | 2633.85 | 30.833 |
| Stance | Cached | 0.45 | 157.60 | 0 |
| Run | Cached | 1.35 | 176.60 | 0 |

Both strategies trigger one matching texImage2D per sheet. Preloading
moves the work earlier and commits 32.73 MiB before play. The run
load alone took 1.44–3.54 seconds in the title simulation. Keep the
optional sheets out of the default startup path. If enabled in a future
build, test selected-hero loading behind a transition on real hardware.

| Bars | Draws | Primitives | Median update ms | Median interval ms |
|---:|---:|---:|---:|---:|
| 0 | 0 | — | 0.0 | 29.05 |
| 6 | 1 | 12 | 0.1 | 29.20 |
| 24 | 1 | 48 | 0.2 | 37.80 |

Each row covers 96 frames. The empty pass reports no draws but can
retain a previous primitive count. Keep the single MultiMesh. Time
resolution and software rendering limit interpretation of small deltas.
