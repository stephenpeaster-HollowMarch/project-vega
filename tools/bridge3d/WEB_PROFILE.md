# Browser frame cost with 1,000 raiders

The first bottleneck on this test machine is **pixel work in overlapping enemy sprites**. A 1080-wide frame still submits the whole scene in the discard pass, yet takes under 3% of the normal time. Omitting only the horde draw saves about 71%. This makes the crowd a better first target than rewriting the simulation.

## Reproduce

Run from the checkout with Godot Web templates, Node, Playwright and Chromium. Only the test export uses the benchmark scene. Never distribute it as a player build.

```bash
bash tools/bridge3d/web_profile.sh
# Set D to the staging directory printed by the script.
CHROMIUM=/usr/bin/chromium node tools/bridge3d/web_profile.cjs "$D/build/web" 1
CHROMIUM=/usr/bin/chromium node tools/bridge3d/web_profile.cjs "$D/build/web" 2
```

The browser harness serves only the local index files. It intercepts WebGL2 draws inside its own test tab. The Godot scene requests one redraw at a time and reads back one pixel to wait for rendering to finish. Each pass drops four warmup frames and takes the median of seven samples. The full pass repeats after the experiments. All draws except the MSAA pass use no multisampling.

## Reference run

Godot 4.7.2, Chromium 156, software WebGL on Linux, gameplay revision f99a838. Wave 1, stationary centered camera, 1,000 animated enemies and 24 rendered allies from 256 recruits. All figures in milliseconds. These are controlled comparisons on a CPU renderer. Hardware GPU counters and physical phone measurements remain open.

| Diagnostic | 540 × 960 | 1080 × 1920 |
|---|---:|---:|
| Simulation CPU, mean per tick | 0.148 | 0.139 |
| Draw calls skipped | 15.9 | 31.1 |
| Rasterizer discard | 26.6 | 53.9 |
| Vertex and submission proxy, discard minus skip | 10.7 | 22.8 |
| Pixel work proxy, first full minus discard | 416.6 | 1,783.1 |
| Full, first and last pass | 443.2 / 565.6 | 1,837 / 1,825 |
| Horde draw omitted | 144.9 | 526.9 |
| Full with 4× MSAA | 614.9 | 2,132.4 |

The 540-wide repeat slowed during a concurrent build. Use the first pass for the estimates. The 1080-wide run predated the narrow crop probe. Run without other builds for comparisons.

- Simulation is a separate mean of 120 battle ticks, beginning with the same 1,000 enemies. It excludes input, animation and rendering.
- Skipping WebGL draw calls retains game and engine preparation, browser scheduling, clears, copies and readback. Treat it as a baseline, not CPU time alone.
- Rasterizer discard retains vertex processing but suppresses fragment work. Its difference from skip includes draw submission and state changes. Full minus discard includes rasterization, texture sampling, blending and downstream work. These are estimates of sensitivity, not independent GPU timers.
- The single instanced call with 1,000 instances identifies the horde. Only the diagnostic hide pass omits it. The source game keeps all units.

## Margin experiment

Reducing the 16-texel margin to four and trimming the empty top reduces quad area by 19.3% on the current single-row sheet. The two 1080 medians were 1,496 and 1,386 ms. However, the rendered comparison at the same pose showed a maximum difference of 12 and a mean of 0.0655. Even the more conservative eight-texel horizontal crop at 540 produced 10 and 0.0544. Both exceed the existing trim check thresholds of 4 and 0.01. Keep the original sampling bounds in gameplay. The experiments run only in the benchmark scene.

A separate 540-wide trial inserted an explicit discard for zero alpha after the texture sample. It reproduced the reference image exactly but did not consistently improve timing. The second discard pass took 438 ms between baseline passes of 449 and 422 ms. Avoid adding this branch to the live shader without hardware evidence.

## Crowd CPU timings

Run a separate disposable export to isolate script time with identical enemy artwork, 256 recruits and fixed rows. The repulse case exercises the spread after knockback. Each result is the median of nine batches of 24 calls after a warm-up pass. The scene clock advances but the simulation stays fixed.

```bash
D=$(bash tools/bridge3d/web_cpu.sh)
CHROMIUM=/usr/bin/chromium node tools/bridge3d/web_cpu.cjs "$D/build/web"
```

Chromium WebAssembly timings in milliseconds per call to `sync_swarm` on this host, comparing 10eedbd with slot reuse and cached row projection in the same export.

| Crowd | Baseline | Updated | Repeat |
|---|---:|---:|---:|
| 1,000 march | 0.904 | 0.546 | 0.529 |
| 1,000 repulse | 1.588 | 1.092 | 1.088 |
| 2,048 march | 1.888 | 1.004 | 1.050 |
| 2,048 repulse | 3.871 | 2.358 | 2.229 |

The separate buffer setter took 0.050–0.058 ms for 98,304 bytes after the change. It measures CPU submission only. The bridge sample includes swarm updates. The draw timer covers the staged main draw callback. None of these measure GPU completion or physical phone FPS. Overdraw remains a separate target.

## Throttled draw callback

```bash
D=$(bash tools/bridge3d/web_cpu.sh --frames)
CHROMIUM=/usr/bin/chromium node tools/bridge3d/web_cpu.cjs "$D/build/web" 1 --frames
```

At 540×960 with Chromium 4× CPU throttling and SwiftShader, the fixture holds 1,000 enemy positions fixed while animation time and both conveyors advance. It uses 64 recruits to keep both belts populated. Discard the first ten frames and take the nearest-rank median and p95 of the remaining 50. The test isolates drawing and belt updates and skips live combat physics.

| Scope | Median ms | p95 ms |
|---|---:|---:|
| Main draw callback | 16.5 | 28.1 |
| 3D sync inside draw | 6.9 | 14.9 |
| Supply display inside sync | 1.3 | 4.2 |
| Header, controls and buttons inside draw | 2.1 | 4.4 |
| Conveyor advance outside draw | 0.6 | 1.6 |
| Frame interval including software rendering | 590.5 | 714.6 |

The 20 ms p95 goal remains open. Nested costs overlap and percentiles cannot be summed. Browser timers are coarse and CPU throttling produces variable pauses. Use hardware WebGL for frame pacing decisions. The measured branch predates the new row controls. Retest those before changing the UI.
