# Wave three crowd depth cost

The local fixture uses Claude's bridge from bd99385. It holds one synthetic
wave-three scene still with 2,048 raiders, 256 recruits, a live fire weapon
and four simultaneous explosions. It uses the existing bridge render path
and skips simulation and menus. All variants draw the full color crowd.

Run from this worktree with Godot 4.7.2, its single-thread Web export
template, Playwright and Chromium. Use a fresh build/depth directory.

```bash
set -eu
export CHROMIUM=/usr/bin/chromium
mkdir -p build/depth/build
git archive bd99385 assets src tests project.godot export_presets.cfg tools/bridge3d | tar -x -C build/depth
bash build/depth/tools/bridge3d/prepare.sh >build/depth/stage-path
d=$(tail -1 build/depth/stage-path)
godot --headless --path "$d" --import
bash tools/depth-cost/export.sh
node tools/depth-cost/run.cjs "$d/build/web" >build/depth/cost.jsonl
python3 tools/depth-cost/results.py build/depth/cost.jsonl
bash tools/depth-cost/check.sh
node tools/depth-cost/run.cjs "$d/build/web" >build/depth/check.jsonl
```

## Timing

Chromium SwiftShader, CPU throttling rate 4, 270 × 480. Each of six
blocks uses a different permutation of full depth, nearest 1,024 only
and depth disabled. The near variant takes the last half of the packed
transforms and adjusts the newest ID to preserve per-instance poses.
Four settle frames precede each 12-frame sample. Readback happens after
timing. Costs exclude building the subset each frame. This is a rendering
cost estimate for a stationary scene, not phone FPS or GPU timestamps.

| Depth coverage | Draw calls | Primitives | Median of block medians (ms) |
| --- | ---: | ---: | ---: |
| Full | 24 | 63,092 | 1,084.05 |
| Near | 24 | 58,996 | 972.67 |
| Off | 23 | 54,900 | 718.50 |

Across paired block medians full cost 350.57 ms more than off (5/6
blocks) and 115.40 ms more than near (4/6). Variation was large.
All six near readback hashes matched full in the timed scene with
explosions at rows 470, 515, 560 and 605. Off differed in every block.

## Occlusion check

Run `python3 tools/depth-cost/results.py build/depth/cost.jsonl build/depth/check.jsonl`.
The second probe moves all four explosions to each of five rows and
compares raw viewport bytes against full depth at that row. The nearer
half matched at 460 and 540 but differed at 220, 300 and 380. Off
differed at all five rows. Reject a fixed cutoff. A candidate for a
future test is a conservative limit based on the farthest active effect,
including its full extent and camera projection. Retain full depth
whenever coverage is uncertain. No production behavior changes here.
