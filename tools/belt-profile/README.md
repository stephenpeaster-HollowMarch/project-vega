# Conveyor CPU and output checks

Run from the repository root with Godot 4.7.2 and its Web templates, Python 3, Node, Playwright, Chromium and LFS assets. Keep commit d501450 available locally as the reference. The disposable export contains a benchmark in place of the player startup scene. Do not distribute it.

```sh
mkdir -p build
stage=$(python3 tools/belt-profile/stage.py)
python3 tools/belt-profile/labels.py "$stage"
CHROMIUM=/usr/bin/chromium node tools/belt-profile/run.cjs "$stage/build/web"
```

The test embeds d501450's original supply and panel functions in a separate build. The Web check compares active instance buffers, counts, active row, belt rows and supply visibility at 320 times spanning multiple wraps, broken pickups, draining belts and full squad rewards. The label test intercepts the ordered drawing arguments from both versions across 640 panel calls. It checks cutoff boundaries, burst positions, glyph sizes, tints and health bars. The retained player uses the original panel code, so the panel samples serve as a noise control. These are command and data checks. They do not compare device screenshots.

Chromium runs on software WebGL at 270×480 CSS pixels with 4× CPU throttling. The isolated belt sample alternates which version goes first in 20 pairs of batches. Each batch advances 48 presentation times against fixed pickup state. The frame test alternates in ABBA order with 64 and 300 recruits and varying player x. It drops 12 warmup frames per count and reports 30 observations per version and count. The panel measurement covers both target_panel calls together. These times exclude GPU completion and do not establish physical phone FPS.

## Results against d501450

In the candidate run, the median time per scroll_supplies call across the isolated batches went from 0.981 to 0.731 ms. This runs before any panel draws. All 320 WebGL buffer comparisons matched. Frame medians for conveyor updates went from 1.15 to 0.95 ms with 64 recruits and 1.20 to 1.00 ms with 300. These are local script timings with noisy scheduling.

The same candidate also tested early label rejection and a bounded caption width cache. All 1,232 drawing commands matched, including 156 bursts, but the combined panel median went from 1.8 to 3.1 ms with 64 and 3.4 to 4.7 ms with 300. The panel experiment was dropped. The retained runtime changes only conveyor updates. Retest panel costs with more samples on hardware before further changes.
