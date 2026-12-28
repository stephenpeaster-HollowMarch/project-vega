# Bullet Belles development handoff

## Current milestone

Stephen has delegated game, art and animation decisions. Keep the approved Vega v04 and crisp cel shading. Preserve reversible review copies. Metatron recommended a VRoid base with Blender refinement and Godot import. Test the face and hair against v04 before adopting that workflow.

The main game remains at /. The [isolated Godot build](../tools/bridge3d/README.md) at /bridge/ shares the battle, feedback and controls. Two wins and one loss matched 10,859 replay ticks in aggregate, with 366 state checkpoints. Tested Chromium with touch at 390×844 and keyboard and mouse at 1280×720. Browser 3D ran around 7 FPS on software rendering in a short test. The studio models, drone and Nyx are provisional. The native simulation and streaming tests do not certify device performance.

## Priority · Full-quality 3D on inexpensive phones and PCs

Stephen prioritizes gameplay and visual polish over hitting exactly 60 FPS for now. Keep browser performance under regression test with full enemy counts. A lower-detail fallback does not satisfy this milestone. The low-end device should only need video decode and input if using remote rendering. Test both efficient client rendering and streaming. No paid infrastructure without budget approval.

Initial isolated localhost Chromium tests used WebGL disabled, 540×960 native llvmpipe software rendering and WebCodecs. A short early battle measured 29 FPS at 19.3 Mbps JPEG and 39.9 FPS at 1.31 Mbps H.264. H.264 averaged 28.1 FPS at 1.79 Mbps starting at 2048 enemies and 256 allies, decreasing as they fought. This is lossy video, a short sample and no WAN latency. The test WebRTC connection did not establish. No stream is published.

The [sustained streaming trial](../tools/bridge3d/BENCHMARK.md) supersedes early FPS estimates for dense scenes. The harness measures delivery to browser canvas with WebGL disabled, preserves 2,048 enemies and 256 allies and includes byte-level render comparisons. In this workspace source /workspace/scratch/measure-env for the extracted Xvfb and PyAV packages.

1. The opening guides players through recruitment, defense, +33 and splitting ×2 across safe windows. The HUD suggests 200 recruits for the Dreadnought. A full squad fans out and fires down center. It reached 256 with 9–20 seconds left before the boss in eight simulated runs. Players can now hold the gold side lane for 1.5 seconds and alternate for six +5% boss damage charges. All eight charged runs without skills finished at 82 seconds versus 85 without charges, with 4,121 kills. Synthetic replays passed for an older report without rail fields, a partial charge and a charged win. Charging now pulses the panels and shows directional arrows. In simulations Vega used Overdrive at boss entry to finish at 75.45 seconds with six charges. Nyx’s skill bar counts down to maximum push once the drones are clear. With 150 recruits against the isolated boss she lost using Repulse on arrival and won at the first MAX cue (4.85 s). Retry advice flags unused or early boss pushes. Winning now freezes the last battle tick for a skippable 1.25-second sequence with six rotating boss assemblies. A synthetic Nyx victory captured during breakup replayed all 4,921 ticks. Losses mark the breach for 1.1 seconds and identify the decisive drone or boss. The skip gesture is consumed before retry. Synthetic feedback replays passed for both loss types and a win. Commander cards show local best clear times. Wins compare simulation ticks with that commander’s previous best. Results compare squad size and damage bonus at the 72-second boss arrival with the same commander’s fastest prior clear, including after a loss. Early defeats and older records without a snapshot omit the comparison. Isolated Chromium reload restored both synthetic times and setups. Six gameplay suites, three synthetic feedback replays and all 366 3D checkpoints passed. Dense frames matched with median CPU sync of 0.82/1.49/1.46 ms for march, Repulse and recovery on llvmpipe. Next improve bridge depth and the Dreadnought silhouette at phone scale. Keep threat order and replay compatibility.
   Nyx has a provisional six-expression portrait and violet twin-tail 3D study. Combat cues include staggered Repulse recovery, Overdrive tracers, a five-step Dreadnought warning and run-specific retry tips.
2. Validate WebRTC ICE and transport with diagnostics, then measure input-to-display on actual hardware. Test hardware encoding, real loss and network jitter before a remote trial. Keep development servers private. Ask for a spending decision before provisioning paid infrastructure.
3. The 42° field of view now looks down at 28° with a longer setback. The hero travels between x=76 and 464 with the same crossing time. Replays read the recorded reach and default to 170 for old reports. Reversal tests check the projected squad at both edges. The 17-column horde fans out at the far end and narrows toward the gates. Keep the ground projection aligned with touch, tracers and the breach line. Perspective needs both side faces, bringing each drone to 48 triangles. Three full-crowd frames matched the full mesh byte for byte in llvmpipe. Profile browser GPU time on hardware and reduce overdraw without reducing enemies. Verify replay parity and the HUD after changes.
4. Prototype the detailed rotating bust in neutral lighting. Keep the scale studies out of production. Test actual physical phones and desktop GPUs when available.

## Verified baseline

Run from the repository root with Godot installed. The existing scratch environment sets XDG_DATA_HOME, XDG_CONFIG_HOME and XDG_CACHE_HOME to /workspace/scratch/data, /workspace/scratch/config and /workspace/scratch/cache.

```sh
godot --headless -s tests/battle.gd
godot --headless -s tests/portrait.gd
godot --headless -s tests/readability.gd
godot --headless -s tests/reactions.gd
godot --headless -s tests/formation.gd
godot --headless -s tests/results.gd
godot --headless --fixed-fps 60 -s tools/horde/benchmark.gd
```

Optionally append `-- /absolute/path/to/Vega-Sunset.glb` exported from the separate viewer. For on-screen timings omit both headless and fixed-fps flags. Each size warms up for 30 frames and measures 180. The native benchmark uses one MultiMesh of placeholder capsules and a simple looping formation. The initial headless run loaded the Sunset GLB and updated 128, 512, 1024 and 2048 transforms. At 2048 the median was 102 microseconds and p95 was 267 microseconds on this cloud machine. This measures CPU buffer preparation and submission only.

Headless formation update and 3D sync with 256 allies and no enemies measured 2 µs median stationary and 175 µs median switching lanes every 15 ticks over 600 samples. This excludes rendering.

With the new lens, a 2,048-enemy / 256-ally local CPU sync sample measured 0.814 ms median marching and 1.418 ms during Repulse. These exclude drawing. The earlier [3D sync benchmark](../tools/bridge3d/BENCHMARK.md#crowd-transform-cost) measures 2,048 enemies and 256 stationary recruits. Caching horizontal coordinates by enemy ID reduced median CPU sync time from 1.92 to 0.34 ms during normal marching. The parity test checks every enemy transform at 366 checkpoints. Rendering and browser latency remain separate measurements.

Keep this handoff current as work lands. Keep private reports, recordings and screenshots outside Git and Relay.
