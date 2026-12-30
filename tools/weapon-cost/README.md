# Wave 3 weapon cost

Run from the repo root with Godot 4.7.2, Web templates, Chromium, Node
with Playwright and Python 3. Only use a disposable stage. The export is
a diagnostic that replaces the game entry point and must stay local.

```bash
set -eu
mkdir -p build
d=$(bash tools/bridge3d/prepare.sh)
godot --headless --path "$d" --import
bash tools/bridge3d/compress.sh "$d"
godot --headless --path "$d" --import
cp tools/weapon-cost/sheets.gd "$d/tests/"
godot --headless --path "$d" -s tests/sheets.gd
bash tools/weapon-cost/stage.sh "$d"
export CPU_RATE=4 CHROMIUM=/usr/bin/chromium
for i in 1 2; do
  node tools/airborne-cost/run.cjs "$d/build/web" >"$d/weapon$i.log"
done
python3 tools/weapon-cost/report.py "$d/weapon1.log" "$d/weapon2.log"
```

The fixed stress scene uses Wave 3 with drops enabled, 2,048 raiders,
300 recruits (24 visible under the normal renderer limit), a furnace brute,
a drill racer, 20 goods and the train. Compare unarmed, fire with nine
burning targets, lightning with ten connected targets and a five-rocket
salvo in flight. Each weapon uses its normal lighting. The lightning
snapshot includes 75 antialiased polylines (two muzzle bolts, five bolt
segments including forks on the first target and 18 on the chain, three
strokes each). This samples an active strike, not its duty-cycle average.

Two warmup blocks precede 16 measured blocks per launch. Order rotates
and reverses, giving every case each position four times. The setup
timer includes preparation and bridge sync. The arms timer covers only
the call to Arms.draw inside the canvas callback. Total includes both,
waiting for the frame, rendering and forced pixel readback. The game
simulation, other canvas effects and HUD are outside this stress test.
The readback is deliberately synchronous. Total is unsuitable for live
FPS estimates. All times are wall clock, so even the draw callback can
include descheduling. Chromium CPU throttling does not emulate a phone GPU.

## Sheet demand on bbff13c

The staged Godot import reports RGBA8 with no mipmaps. The cores sheet
uses 4 MiB decoded and the flame sheet 3 MiB. Their imported .ctex files
are 894,748 and 812,978 bytes. These are texture payloads only. Runtime
driver allocations and any temporary CPU copies are separate.

At the game's 540-unit logical width and 1× to 2× output scale:

| Use | Source cell | Destination width at 1× | At 2× |
|---|---:|---:|---:|
| Resting core | 128 | 86 | 172 |
| Rocket near launch | 128 | up to 96 | up to 192 |
| Main flame, fully extended | 256 | at least 173 | at least 346 |

Widths refer to the local rectangle before rotation and clipping.
The minimum flame width follows from the 150-unit distance floor,
1.12 reach, minimum pulse factor 0.92 and 1.12 width. It grows with
distance. A half-resolution sheet would undersample even the 1× cases.
Retain both sheets. This is a sampling estimate, not a visual review
or a claim that players can perceive a specific change.

## Results on bbff13c

Two Chromium SwiftShader launches at 270×480, 4× CPU throttling. All
four rendered states were distinct and their hashes matched across
launches. 128 timed frames. Times are medians in ms, A / B.

| Case | Lamps | Arms.draw | Synchronized total | Paired total change vs plain | Paired MAD |
|---|---:|---:|---:|---:|---:|
| Plain | 1 | 0 / 0 | 324.10 / 364.95 | 0 / 0 | 0 / 0 |
| Fire | 2 | 1.65 / 1.60 | 343.65 / 379.00 | 15.15 / 15.80 | 19.10 / 39.30 |
| Lightning | 4 | 8.70 / 9.80 | 356.95 / 408.30 | 35.70 / 36.55 | 40.70 / 32.55 |
| Rockets | 1 | 1.60 / 1.70 | 333.70 / 367.65 | 10.75 / 4.45 | 15.65 / 10.65 |

Lightning took longer to submit than either other weapon in all 32 paired
blocks. The median paired excess was 6.70 / 7.90 ms over fire and
6.80 / 7.75 ms over rockets. Prioritize measuring command generation
and polyline submission separately. The full-frame differences have
high variability and include the different lamp counts. No live build
changes or device results.
