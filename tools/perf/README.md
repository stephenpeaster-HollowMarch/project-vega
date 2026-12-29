# Browser CPU and transfer checks

The tools here run outside the player. Use Godot 4.7.2 with matching Web templates, Python 3, Node.js, Playwright, Chromium and a checkout with LFS assets and commit 1b32e4d. Run from the repository root. Keep both exports local.

## Measure the crowd port

```sh
mkdir -p build
stage=$(python3 tools/perf/stage.py)
CHROMIUM=/usr/bin/chromium node tools/perf/compare.cjs "$stage/build/web" > build/profile.log
tail -51 build/profile.log
```

The disposable scene alternates the 1b32e4d enemy update and the current checkout in ABBA order. Both use the same renderer, camera, shadows, viewport, input state and advancing animation clock. Each mode runs 72 frames. Drop 12 warmup frames and compare 30 observations per implementation. The phone-sized layout uses a 270×480 CSS viewport, software WebGL and Chromium 4× CPU throttling. Each mode starts with 1,000 enemies and two moving conveyors. Normal play uses Vega and 64 recruits. Overdrive uses Vega and 300 recruits. The black hole uses Nyx and 300 recruits and advances the attraction simulation from landing. The latter two enable full-squad rewards. This is a controlled stress fixture. It skips the rest of battle physics, live targeting and player inputs.

The timers cover selected script call sites, including argument evaluation. They omit GPU completion and all uninstrumented code. Only sync_swarm changes between samples. Other timings vary with the scene and browser scheduling. Small values are especially noisy due to clock resolution. Run in isolation and repeat before using the results for budgets. Do not infer physical phone FPS.

## Audit a clean export

```sh
player=$(bash tools/bridge3d/prepare.sh)
godot --headless --path "$player" --import
godot --headless --path "$player" --export-release Web
node tools/perf/transfer.cjs "$player/build/web" "$player/build/sidecars"
CHROMIUM=/usr/bin/chromium node tools/perf/startup.cjs "$player/build/web" "$player/build/sidecars"
```

The optional sidecar directory must be new. Each gzip and Brotli stream is decoded and checked against the original bytes. The startup harness uses loopback, 100 Mbps down, 10 Mbps up, 40 ms emulated latency and fresh browser contexts with caching disabled. The timer runs from navigation to removal of the Godot loading overlay, including page startup. It does not measure first playable input. The harness checks both compressed and decoded sizes for the WebAssembly and game pack requests.

For a compatible host, negotiate Accept-Encoding, serve the requested path with Content-Encoding br or gzip and Vary: Accept-Encoding, keep application/wasm for the engine and retain uncompressed fallbacks. Check actual transfer sizes before changing a host that may already compress these files. No hosting change is part of this test.

## Download sizes at 2ec4a06

Bytes in a clean release Web export. The four main files exclude optional icons, splash image, audio worklets and HTTP headers.

| Resource | Original | gzip 6 | Brotli 5 |
|---|---:|---:|---:|
| Game pack | 58,737,628 | 58,144,794 | 58,194,440 |
| WebAssembly | 39,514,754 | 10,185,394 | 8,300,310 |
| JavaScript | 279,815 | 69,148 | 65,970 |
| HTML | 5,444 | 2,186 | 1,916 |
| Total | 98,537,641 | 68,401,522 | 66,562,636 |

Brotli saves 31.98 MB versus an uncompressed response, including 31.21 MB from the engine alone. The difference from gzip is just 1.84 MB. Prioritize engine transfer encoding. The pack saves less than 1% with either encoding, so measure decode costs before compressing it.

The largest imported resources are Vega scene (5.49 MB), Nyx scene (5.40 MB), Vega play (3.45 MB), siege (3.17 MB), goods (2.95 MB) and Nyx play (2.68 MB). The four commander sheets total 17.02 MB. Although film.gd loads only the selected commander's sheets into memory, both sets cross the network in index.pck. A future split could defer 8.07 MB for a Vega start or 8.94 MB for Nyx. Verify both menu paths, mid-session switching, cache updates and offline recovery before adopting this. These savings are estimates and are separate from the measured compression results.

## Script costs at 2ec4a06

Top five of 16 measured call sites per mode, ranked by baseline mean. Cells show milliseconds per frame before → after. The dash means outside that mode's baseline top five.

| Function | Normal | Overdrive | Black hole |
|---|---:|---:|---:|
| sync_swarm | 4.790 → 3.073 | 3.927 → 2.713 | 3.717 → 2.700 |
| scroll_supplies | 1.657 → 2.010 | 2.403 → 1.517 | 1.903 → 1.860 |
| sync_allies | 0.950 → 0.643 | 1.837 → 0.757 | 0.990 → 1.033 |
| Conveyor.advance | 0.473 → 0.527 | 0.673 → 0.523 | — |
| sync_hud | 0.447 → 0.383 | 0.403 → 0.413 | 0.713 → 0.407 |
| tick_well | — | — | 1.220 → 1.410 |

Crowd update means fell by 36%, 31% and 27%. No other call site was optimized here. Variability in unchanged methods warrants caution about exact percentages. The next consistent cost is scroll_supplies. Break down its row projections, material changes and object updates before changing it. The HUD timer measures the invalidation check, excluding deferred HUD redraws.

## Cold loader observations

The four local runs in order took 18.835 s raw, 15.545 s Brotli, 15.988 s Brotli and 16.649 s raw. The two-run averages were 17.742 s and 15.767 s. With only two samples per variant, treat this as a direction check. WebAssembly response completion moved from 6.933–7.040 s to 1.936–2.230 s. The pack still took 6.940–7.055 s compressed compared with 8.683–8.776 s raw. Real networks and phone hardware remain untested.
