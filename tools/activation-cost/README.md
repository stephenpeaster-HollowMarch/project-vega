# First-use links and jackpot CPU cost

Run from repository root with Godot 4.7.2, Web templates, Chromium,
Playwright for Node and Python 3. Use a disposable compressed stage.
Each Web diagnostic replaces the stage's export. Never deploy it.

```bash
set -eu
mkdir -p build
d=$(bash tools/bridge3d/prepare.sh)
godot --headless --path "$d" --import
bash tools/bridge3d/compress.sh "$d"
godot --headless --path "$d" --import
export CHROMIUM=/usr/bin/chromium CPU_RATE=4
bash tools/activation-cost/stage.sh "$d"
for n in 0 1; do
  FIRST=$n node tools/activation-cost/run.cjs "$d/build/web" >"build/activation$n.log"
done
python3 tools/activation-cost/analyze.py build/activation{0,1}.log
bash tools/activation-cost/parity.sh "$d"
bash tools/activation-cost/coins.sh "$d"
for n in 0 1; do
  node tools/airborne-cost/run.cjs "$d/build/web" >"build/coin-check$n.log"
done
python3 tools/activation-cost/coins.py build/coin-check{0,1}.log
```

## Activation baseline on 7fefb70

The first export uses the staged jackpot script. To repeat the original
baseline after applying the cache, restore the original in the disposable
stage before export with `git show 7fefb70:src/jackpot.gd >"$d/src/jackpot.gd"`.
The parity and coin tests always compare that revision against the
working tree. The game runs with physics paused, 512 threats, 120 recruits
and hand-stepped times. The test page supplies inert video, vibration and
full-screen interfaces. Two fresh 270×480 SwiftShader launches at 4× CPU
throttling reverse hero order. Wrappers count WebGL program links without
forcing completion. Shader uniform names identify the two screen effects.

| First hero | Activation | All new links | First draw interval ms | Repeat interval ms |
|---|---|---:|---:|---:|
| Vega | Dark World | 8 | 653.1 | 181.1 |
| Vega | Black hole | 3 | 265.5 | 168.9 |
| Nyx | Black hole | 8 | 285.3 | 195.1 |
| Nyx | Dark World | 3 | 250.1 | 181.8 |

Each first activation linked its own screen effect once. Repeats linked
nothing. Intervals include other rendering and scheduling. The order
effect suggests shared first-use work, without identifying the exact
source of the delay. No warmup or shader changes.

For each launch, compare 32 burst ages against the same scene with only
the coin effect suppressed. Keep purse and shop behavior identical.
Median paired draw-command cost was +4.80 / +4.35 ms with burst peaks
of 17.1 / 15.6 ms. Whole-frame differences +10.45 / +2.85 ms were smaller
than their median absolute deviations of 14.0 / 19.45 ms.

## Cached coin paths

Compute each coin's landing point, return curve and spin parameters
once per jackpot instance. Keep the same operations, vector types
and 64-bit scalar values. Extra packed data is 4,704 bytes per instance
before array overhead. Initialization cost moves to object construction.

The headless test compares 644 command sequences across all four ranks.
The separate Web export draws only the payout, alternating stock and
candidate order, and compares complete RGBA bytes after every draw. The
timer covers Jackpot.draw only. Readback and comparisons are excluded.
Both launches matched at every measured age, 256 pairs in total.

| Launch | Stock median ms | Cached median ms | Median paired saving ms | Faster pairs |
|---|---:|---:|---:|---:|
| A | 6.00 | 3.90 | 1.15 | 94/128 |
| B | 5.95 | 4.65 | 1.45 | 102/128 |

Median paired savings were positive in both draw orders in both launches.
These figures describe CPU submission in throttled Chromium. Physical
phone frame rates and end-to-end latency remain unmeasured.
