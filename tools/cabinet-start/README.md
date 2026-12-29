# Cabinet launch probe

Copy tools/cabinet-start into both revisions and run the following in each
clean checkout with Godot 4.7.2, matching Web templates, Chromium, Node
with Playwright and Python 3. Only instrument a fresh staging directory.

```bash
set -e
d=$(bash tools/bridge3d/prepare.sh)
godot --headless --path "$d" --import >"$d/import.log" 2>&1
python3 tools/cabinet-start/stage.py "$d"
godot --headless --path "$d" --export-release Web >"$d/export.log" 2>&1
CPU_RATE=1 CHROMIUM=/usr/bin/chromium node tools/cabinet-start/run.cjs "$d/build/web" 1 >"$d/boot.log"
python3 tools/cabinet-start/report.py "$d/boot.log"
```

Run each directory twice in alternate order. Never ship the instrumented
export. Each run uses fresh local storage, loopback and a 270 × 480
viewport. Browser fullscreen and vibration are stubbed. No input, pixel
readback or logging occurs before 12 post-draw signals. The first draw is
measured from navigation using performance.now(). Phase deltas are Godot
clock spans since the preceding marker, not isolated function costs.
In particular the boss span includes both crowd texture initializations,
and the final span includes the rest of game drawing and renderer work.
Post-draw does not measure physical display latency.

## Measurements on ff39b1e

Godot 4.7.2, Chromium SwiftShader, CPU_RATE=1. Milliseconds in launch
order. The trial includes both imported mipmaps and staged raider bounds.

| Build | Bridge script load | Crowd and boss setup | After hero sheets through first draw | Navigation through first draw |
|---|---:|---:|---:|---:|
| Trial 1 | 2554 | 244 | 5639 | 15431 |
| Original 1 | 2281 | 392 | 5140 | 13349 |
| Original 2 | 1987 | 336 | 5664 | 12337 |
| Trial 2 | 2104 | 200 | 4946 | 11805 |

Crowd and boss setup fell by 148 and 136 ms. The earlier resource load
took longer in both pairs. Total launch moved in opposite directions.
Consider the change for memory savings, with a larger Web download.
The next experiment should separate first render work from the time
spent decoding bridge resources and measure input gaps during warmup.
All four launches loaded both Vega sheets before the first cabinet
frame. Nyx loaded neither. The cabinet needs no celebration poses.
