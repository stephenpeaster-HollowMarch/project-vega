# Cabinet and combat profiling

Run from the repository root with Godot 4.7.2 Web templates, Playwright and Chromium. The disposable export contains scripted input and timing probes. Never distribute it.

    stage=$(python3 tools/arcade-cost/stage.py)
    CHROMIUM=/usr/bin/chromium node tools/arcade-cost/run.cjs "$stage/build/web" > "$stage/timing.log"
    python3 tools/arcade-cost/report.py "$stage/timing.log"

The test uses a new browser profile, SwiftShader, a 270 × 480 CSS viewport and 4× CPU throttling. This is neither phone hardware nor a network test.

* Menu ready measures from the start of the main scene's ready callback. Menu open starts immediately before opening the cabinet. Both end with the first post-draw signal and include the world behind the cabinet. They exclude earlier download and resource preloading.
* Paint covers the three arcade draw callbacks, including command submission. It excludes GPU completion. The synthetic tap includes the intentional wait before zoom. First gameplay frame starts at the process signal on the frame gameplay starts.
* Continue and board are opened directly over a stopped simulation, without posting scores. The board starts by shrinking the existing picture, so its first frame is distinct from a fully revealed leaderboard.
* Freeze the active boss beam and Overdrive with 1,000 raiders and a full visible squad. Repeat valid light segments to exercise eight lines, and use fourteen fixed rectangular pickup masks. Measure only the crowd lamp count or only the Overdrive mask count, keeping the other at maximum. Discard three frames per block then sample ten post-draw intervals in on/off/off/on order. These are whole-frame comparisons, not GPU timers. Opposite signs in consecutive comparisons indicate uncertainty.
* Measure only the script call drawing 26 overlapping launches at 180 ms into flight with real projected squad positions. Exclude four redraws. This measures command construction, not rasterization.

## What can wait until after the first playable frame?

With the current one-pack export, none of the four runtime files can wait. HTML boots JavaScript and the engine needs both WebAssembly and the game pack. The four commander sheets inside that pack are a separate question. Their compressed texture sizes are approximately:

| Commander | Movement | Reactions |
| --- | ---: | ---: |
| Vega | 3.45 MB | 5.49 MB |
| Nyx | 2.68 MB | 5.40 MB |

The play sheet contains idle and all movement clips. The scene sheet contains fall, win and hop. A hit also uses the fall clip. Both sheets currently load together in film.gd on the first pose for a commander. The cabinet uses separate title art, but Vega warms up underneath it before the player chooses a commander.

For a Vega start, both Nyx sheets (8.07 MB) can wait if a separate pack is available before switching. For a Nyx start the current warmup still uses Vega, so simply delaying Vega would break startup. Without changing the cabinet flow, the safe opportunity there is to fetch Nyx while the player is choosing and verify both sheets before entering the dive. Both scene sheets are absent from the initial idle clip, but deferring either selected reaction sheet to the first hit would move a decode stall into combat. Keep selected sheets resident before deployment. Validate offline startup, immediately choosing Nyx, switching commanders, cancelled downloads, integrity and retries before enabling any network split. No production download path was changed.

## Cold menu recheck, independent of the new cabinet

The requested three fresh pairs used the same two instrumented exports as 9d3f63a (471e9e8 baseline and b2827de candidate) with the pair-count restriction relaxed for the odd sample count. New Chromium process per launch, 4× throttle, alternating order AB, BA, AB. OS disk caches may persist. Times in ms from main ready to first post-draw and from deploy to first post-draw.

| Pair | Base menu | Candidate menu | Base deploy | Candidate deploy |
| --- | ---: | ---: | ---: | ---: |
| 1 | 25359 | 23238 | 349 | 459 |
| 2 | 23086 | 25950 | 234 | 434 |
| 3 | 25332 | 29506 | 284 | 383 |

Median paired differences were +2,864 ms for menu and +110 ms for deployment. The rig-only work was cheaper but the complete launch did not reliably improve. Keep b2827de out of the default build.

## Measured on 1fef3fc

One fresh software Chromium launch reported these engine timings. The first menu interval overlaps 3D warmup. It is not the cost of drawing the cabinet alone. The board result measures its transition, not steady state.

| Screen | First post-draw interval, ms | Arcade draw callbacks, ms |
| --- | ---: | ---: |
| Cabinet from main ready | 31562.1 | 9.2 |
| Cabinet from open_menu | 14404.3 | 9.2 |
| Continue | 305.9 | 116.0 |
| Board transition | 104.6 | 30.8 |

The synthetic tap reached the first gameplay post-draw in 804.1 ms including the button delay. The first gameplay frame took 388.4 ms. The underlying 3D world was already warm. Continue merits a separate first-use vs warm check. Do not apply the previous idle viewport suspension to the zoom without testing when it resumes.

The frozen beam naturally supplied two lights and six boxes. At the requested stress counts, the 270 × 480 viewport gave these whole-frame intervals in ms on SwiftShader:

| Test | On median | Off median | On minus off by pair |
| --- | ---: | ---: | --- |
| 8 light lines on 1,000 raiders | 837.50 | 839.30 | −2.20, +42.25 |
| 14 Overdrive boxes | 686.45 | 670.60 | −102.25, +121.10 |

Both comparisons reversed direction. Neither isolates a reliable shader penalty. Keep both effects and recheck on hardware. For 26 simultaneous launches, 20 draw_bodies samples yielded a 17.85 ms median and 9.70–83.80 ms range. Measure dust circle construction and per-body lighting separately before changing either.

The title and first Vega gameplay frame cached just vega_play and vega_scene. Switching to Nyx added both Nyx sheets. This confirms the resource-cache boundary, not a deferred network request.
