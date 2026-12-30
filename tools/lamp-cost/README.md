# Wave 2 lamp cost

Local diagnostic only. Use the game version with the eight-lamp bridge
(bbff13c). The probe replaces the disposable Web entry point. Never ship it.
Use Godot 4.7.2 with Web templates, Playwright, Chromium and Python 3.

```bash
set -eu
mkdir -p build
l=$(bash tools/bridge3d/prepare.sh)
godot --headless --path "$l" --import
bash tools/bridge3d/compress.sh "$l"
godot --headless --path "$l" --import
bash tools/lamp-cost/stage.sh "$l"
export CPU_RATE=4 CHROMIUM=/usr/bin/chromium
for i in 1 2; do
  node tools/airborne-cost/run.cjs "$l/build/web" >"$l/lamps$i.log"
done
python3 tools/lamp-cost/report.py "$l/lamps1.log" "$l/lamps2.log"
```

Fixed synthetic Wave 2 snapshot at 270×480. Submit 2,048 raiders, 300
recruits (the standard 24 shown), two special troops, 20 goods, the
commander film and three gates. Only the existing lamp count uniforms
change between draws. All cases use the same eight lamp slots. Four
enables the first four. The material cases enable eight for only that
group, with both allied and enemy squads grouped under crowd. The
benchmark excludes changing simulation, lamp selection and the HUD.

After two warmup blocks, each of 12 blocks cycles through the eight cases
with a rotated start and alternating direction. The timer covers uniform
updates, waiting for the next frame, drawing and synchronized image
readback. Report median intervals and median within-block differences
from zero lights. Check the second warmup's pixel hashes across launches.
Readback forces completion but adds overhead. These software-renderer
measurements are unsuitable for predicting phone FPS or precise GPU time.

The report rejects missing blocks, altered counts, differing frames
between runs and any pair of cases that produce identical pixels. MAD is
the median absolute deviation of the paired differences. A negative
difference inside the observed variability is not evidence that adding
lights improves performance.

### Vertex workload

The staged headless check records mesh vertex and index counts in mesh.log.
From the same fixture, counting unique input vertices per instance once:

| Group | Geometry | Vertices | Eight lamp iterations each |
|---|---|---:|---:|
| Crowd and squad | (2,048 + 24) × 8 | 16,576 | 132,608 |
| Conveyor goods | 20 × 12 | 240 | 1,920 |
| Barrier | 3 gates × 12 | 36 | 288 |
| Troop | 2 × 2 passes × 6 | 24 | 192 |
| Film | 1 × 12 | 12 | 96 |

Crowd accounts for 98.2% of this input workload. This estimates loop
iterations from geometry, not GPU time. Index reuse, culling, depth
passes, shader compiler choices and fragment cost affect actual work.

### Results on bbff13c

Two independent Chromium SwiftShader launches with 4× CPU throttling.
All eight pixel hashes were distinct and repeated across launches.
192 timed frames total. Times in ms.

| Case | Median A | Median B | Paired change A / B | Paired MAD A / B |
|---|---:|---:|---:|---:|
| Zero | 384.90 | 354.20 | 0 / 0 | 0 / 0 |
| Four | 384.30 | 330.80 | +19.15 / −12.20 | 34.95 / 24.70 |
| Eight | 371.40 | 351.45 | −3.45 / +9.25 | 31.65 / 21.80 |
| Crowd | 378.25 | 334.00 | +5.70 / −1.85 | 36.25 / 50.75 |
| Troop | 361.60 | 350.40 | +10.45 / +4.60 | 18.45 / 39.45 |
| Goods | 374.35 | 337.20 | −2.65 / −7.20 | 31.70 / 36.70 |
| Film | 357.25 | 332.30 | −11.75 / −6.45 | 34.45 / 35.60 |
| Barrier | 361.30 | 333.00 | −8.80 / −9.90 | 19.55 / 31.00 |

No timing difference exceeded its paired MAD. This test cannot reliably
rank material times or justify lowering the cap. Profile crowd first with
hardware GPU timers on a physical device, retaining full counts.
