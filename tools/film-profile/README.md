# Web film and item sheet measurements

Use Godot 4.7.2 with Web export templates, Node with Playwright, Chromium
and Python 3. Copy this tools/film-profile folder into each checkout.
Run `bash tools/film-profile/export.sh` in each. Keep the printed staging
paths as OLD (59cd572), FILM (3a39ed6) and FIX (decoder change). These
exports replace the entry scene for testing only. Never distribute them.

```bash
export CPU_RATE=4 CHROMIUM=/usr/bin/chromium
probe=tools/film-profile
node "$probe/run.cjs" "$OLD/build/web" 1 >old.log
node "$probe/run.cjs" "$FILM/build/web" 1 >film.log
node "$probe/run.cjs" "$FILM/build/video" 1 video >video.log
python3 "$probe/report.py" old.log film.log video.log
node "$probe/run.cjs" "$FILM/build/transition" 1 video >before.log
node "$probe/run.cjs" "$FIX/build/transition" 1 video >after.log
python3 "$probe/report.py" --transition before.log after.log
```

The Wave 3 fixture uses the game's developer jump and no further input.
A fresh 270 × 480 browser records 60 post-draw intervals. Compare the
last 50 after checking simulation time, stage, recruits, living enemies
and adaptive quality on all 60. Fullscreen and vibration are stubbed.
Storage rows for texImage2D give width, height, internal format, format
and type. The reported base texture bytes exclude driver overhead,
staging copies, mipmaps and other resources. This uses default imports
without the optional compression pass.

The isolated Continue fixture keeps the countdown running, with sound
stubbed. After five frames it compares normal playback with the same
player paused, reversing order for Nyx. The transition fixture requests
each follow-up directly, measures from 0.3 to 2.6 seconds into the act,
and checks the loop's playback flag and the visible playhead. Counts are
WebGL uploads of 768 × 1152 frames across all reels, not displayed FPS.
No pixel readbacks occur. CPU throttling and software rasterization are
stress tests and cannot predict physical phone speeds.

## Results on Godot 4.7.2, 4× Chromium CPU throttle, SwiftShader

Two pairs in opposite order, 59cd572 vs 3a39ed6. Wave 3 median/p95 ms:

| Order | Previous | Filmed |
|---|---:|---:|
| Filmed first | 318.7 / 655.5 | 378.15 / 650.4 |
| Previous first | 417.9 / 724.4 | 478.3 / 1361.6 |

The second pair logged RGBA8 uploads (32856, 6408, 5121) for the
2048 × 1768 sheet in both builds and 4096 × 3840 only in the filmed
build. Extra base storage is 60 MiB. Each pair matched all 60 workload
samples, ending with 120 recruits, 168 enemies and quality step zero.
These are whole-build differences. Timing varies substantially and the
additional shader operations and item sheet were introduced together.

Continue idle median frame ms playing/paused: Vega 69.45/31.7,
Nyx 70.4/29.1. Playing uploaded 11.72 and 12.75 video frames per
second respectively. Playback advanced 3.53 s in 3.75 s and 3.64 s
in 3.84 s. Paused controls recorded zero uploads after the warmup.
The 24 fps source alone cannot guarantee 24 displayed updates.

Transition trials, one run per condition on the same browser profile.
The extra loop stayed active throughout all four baseline samples.
After stopping it at the existing 120 ms handoff, the visible playhead
continued advancing in each case.

| Pilot and action | Median ms before | Median ms after | Uploads per frame before → after |
|---|---:|---:|---:|
| Vega rise | 154.2 | 73.9 | 2 → 1 |
| Vega timeout | 150.6 | 48.2 | 2 → 0.98 |
| Nyx rise | 207.85 | 78.0 | 2 → 1 |
| Nyx timeout | 118.2 | 44.15 | 2 → 0.98 |
