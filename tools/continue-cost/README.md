# Continue countdown cost

Run in a clean checkout with Godot 4.7.2 and matching Web export templates,
Node with Playwright available and a local Chromium. Keep exports under build/.
The stages copy src and assets, instrument the existing arcade callbacks and
replace the entry scene only in disposable projects. Never ship either export.

```bash
set -e
export CHROMIUM=/usr/bin/chromium
base=$(python3 tools/continue-cost/stage.py)
prep=$(python3 tools/continue-cost/stage.py --prep)
for rate in 1 4; do
  CPU_RATE=$rate node tools/continue-cost/run.cjs "$prep/build/web" 1 > build/prep-$rate.log
  CPU_RATE=$rate node tools/continue-cost/run.cjs "$base/build/web" 1 > build/continue-$rate.log
  python3 tools/continue-cost/report.py build/{continue,prep}-$rate.log
done
```

The final node argument is device scale factor at 270 × 480 CSS pixels.
Repeat both commands with 2 to compare at 540 × 960 backing resolution.
Each fresh browser warms the menu for five frames. Three visits to Vega's
Continue screen each sample ages 0.18, 1.18, …, 9.18 seconds twice with
automatic processing disabled. Audio is stubbed. The experiment inserts
five separate frames before each first digit to call TextServer.font_render_glyph
at nominal size 300 for fill and outlines 44, 30, 18 and 8. This probes
cache reuse. It would delay the countdown if copied directly into play.

CPU records contain visit, digit offset from 9, repeat index, then microseconds
through frame_post_draw, back, body, front, digit and coin. Digit and coin are
nested in back and front. Through-draw includes scheduling and does not measure
GPU completion. Readback follows the first sample of each pair outside the timer
and can affect pacing. Repeat visits compare all pixel bytes at each sampled age.
The report also compares ten pixel hashes across runs. Preparation timings
measure just the synchronous call. No concurrent gameplay, device FPS or
end-to-end transition latency is measured.

## Initial findings on c95612f

Chromium with SwiftShader, one fresh launch per cell. Times in ms. First
digit is a single observation, later digits and revisits are medians.
Treat differences between launches as exploratory.

| backing / CPU | first digit | later digits | revisit digit | first digit after prep | worst prep call | through draw on opening, baseline / prepared |
|---|---:|---:|---:|---:|---:|---:|
| 270×480 normal | 54.2 | 3.0 | 0.1 | 63.0 | 63.5 | 145.7 / 200.6 |
| 270×480 4× slowdown | 341.5 | 13.1 | 0.2 | 268.9 | 229.9 | 465.6 / 504.9 |
| 540×960 normal | 100.1 | 2.8 | 0.1 | 38.8 | 18.8 | 242.6 / 143.2 |

All 30 cross-export pixel fingerprints matched. The first digit accounts
for most of the opening callback cost, though substantial time also falls
outside callbacks. The larger backing size showed a possible gain, but both
smaller tests had longer opening draws even before charging preparation.
Keep nominal-size preparation out of production. Next isolate fill versus
each outline and check actual raster sizes at different viewport scales
before considering a targeted preload. Avoid moving work into active play.
