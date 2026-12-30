# Fire under simultaneous explosions

Use Godot 4.7.2 with the Web templates, Chromium and Playwright. Follow
the staging step for [combat films](../combat-films/README.md) at 4c464cf.
Substitute the printed path. Use a disposable stage only. This restores
the original sword and gunfire code and replaces the test entry point.

```bash
export CHROMIUM=/usr/bin/chromium
bash tools/combat-films/stage.sh
bash tools/fire-cost/run.sh build/combat.XXXXXX
python3 tools/fire-cost/results.py build/combat.XXXXXX/fire.jsonl
```

The benchmark keeps Wave 3 at the same simulated instant with all 2,048
raiders in the depth and color passes, 256 recruits, 24 visible allies
and a one-second-old fire weapon. It runs the existing Jet constructor
with one_piece enabled for the current flame and disabled for rolling
fire. Both stay resident. Only one draws. The four explosions are 180 ms
old at rows 470, 515, 560 and 605. A counter in the disposable copy of
Siege.blast verifies how many have reached an active animation cell.
No production code or visual assets change.

A and B are current, C and D rolling. B and D include four explosions.
Four balanced blocks put each mode in each position once. Six bridge
syncs and four settle frames precede each eight-frame sample. Godot
updates the bridge every measured frame with the same input. Script
time covers sync and frame intervals run between post-draw callbacks.
GPU readback for a sanity check happens outside the timed window.

The browser uses Chromium SwiftShader, 270×480 with 4× CPU throttling.
This is a software stress profile. Absolute frame times cannot predict
phone performance. The scene excludes simulation, menus and audio.

## Results

Each row pools 32 measured frames. Times are milliseconds.

| Mode | Draws | Primitives | Median sync | Median interval | p95 interval |
|---|---:|---:|---:|---:|---:|
| A current | 23 | 63076 | 28.60 | 1495.85 | 3563.7 |
| B current + four | 24 | 63092 | 24.30 | 1288.10 | 2833.0 |
| C rolling | 21 | 62276 | 34.15 | 1529.80 | 2819.4 |
| D rolling + four | 22 | 62292 | 33.25 | 1265.60 | 2607.7 |

Both variants add one draw and 16 primitives for four explosions.
Current fire uses five puff instances, 23 secondary flames and the strip.
Rolling fire uses 42 puff instances. Current adds two draws and 800
primitives. With four explosions its sync median was lower in all four
paired blocks by 0.30, 2.05, 4.85 and 36.25 ms. Overall paired frame
interval differences were +205, +572, −375 and −65 ms. The direction
also reversed without explosions. Variability exceeds the apparent
difference. Retain the current effect. These data cannot establish a
frame-rate win or a speedup from adding explosions.
