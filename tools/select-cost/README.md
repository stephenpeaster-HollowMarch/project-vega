# Character selection playback cost

Local diagnostic only. Requires Godot 4.7.2 with Web templates, Chromium,
Playwright for Node and Python 3. Use a disposable stage. Never ship this
export. Run from the repository root.

```bash
set -eu
mkdir -p build
d=$(bash tools/bridge3d/prepare.sh)
godot --headless --path "$d" --import
bash tools/bridge3d/compress.sh "$d"
godot --headless --path "$d" --import
godot --headless --path "$d" -s tests/arcade.gd
bash tools/select-cost/stage.sh "$d"
export CPU_RATE=4 CHROMIUM=/usr/bin/chromium
for i in 0 1; do
  node tools/select-cost/run.cjs "$d/build/web" "$i" >"$d/select$i.log"
done
python3 tools/select-cost/report.py "$d/select0.log" "$d/select1.log"
```

The probe uses the real Arcade layer including the cabinet, glass and
subviewports. It skips the coin interaction, other game systems and sound.
After 24 title draws it starts the first selection with the normal 450 ms
greeting delay, then uses the ordinary swap path for the other pilot.
Startup reports the synchronous greeting call (including resource load
and play), elapsed time through the first post-draw signal, and elapsed
time until the live portrait is eligible. Eligibility requires both a
playhead past 60 ms and another 300 ms after the scheduled greeting.
It does not establish when a physical screen presents the frame.

After the selection entrance, measure 36 post-draw intervals with playback
running and 36 with the same player paused. Discard three transition
frames before each window. The cabinet keeps drawing in both cases.
Reverse pilot order between launches so each pilot runs first once and
each has one held-first comparison. Check both WebGL texture upload paths
for 576×1104 updates. A covered frame is one in which the arcade's
existing alive() check falls back to the portrait while the player is
still running. Count playhead wraps separately.

The difference in median frame interval estimates incremental playback
cost including decoding, uploads, browser scheduling and rendering.
It cannot isolate decoder CPU time. The sample is a 270×480 Chromium
SwiftShader viewport at 4× CPU throttling, not a physical phone test.

## Results on 7fefb70

Two independent launches, 288 measured intervals. Times in milliseconds.
Differences use unrounded values.

| Pilot and order | Greeting | First draw | Eligible | Playing p50 / p95 | Held p50 / p95 | Median change |
|---|---:|---:|---:|---:|---:|---:|
| Vega initial | 120.1 | 154.9 | 837.5 | 97.8 / 114.7 | 72.4 / 90.0 | +25.3 |
| Nyx swap | 85.7 | 122.0 | 306.0 | 84.0 / 121.9 | 65.3 / 88.3 | +18.7 |
| Nyx initial | 76.8 | 106.8 | 842.5 | 84.8 / 137.4 | 69.5 / 94.5 | +15.3 |
| Vega swap | 75.7 | 114.7 | 382.4 | 94.5 / 181.6 | 76.2 / 101.6 | +18.2 |

All four playing windows had 35 texture updates, 34 forward playhead
steps, one loop wrap and two portrait-eligible fallback frames. All held
windows had zero for all four counts. Only the selected player was
running during sampling and closing stopped both. Review the eligibility
check at loop boundaries if a swap to the still portrait is visible on
hardware. There is no evidence here of a second decoder running at once.
