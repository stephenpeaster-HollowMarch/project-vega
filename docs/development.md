# Bullet Belles development handoff

## Current milestone

Stephen has delegated game, art and animation decisions. Keep the approved Vega v04 and crisp cel shading. Preserve reversible review copies. Metatron recommended a VRoid base with Blender refinement and Godot import. Test the face and hair against v04 before adopting that workflow.

The main game remains at /. The [isolated Godot build](../tools/bridge3d/README.md) at /bridge/ shares the battle, feedback and controls. Two wins and one loss matched 10,859 replay ticks in aggregate, with 366 state checkpoints. Tested Chromium with touch at 390×844 and keyboard and mouse at 1280×720. Browser 3D ran around 7 FPS on software rendering in a short test. The studio models, drone and Nyx are provisional. The native simulation and streaming tests do not certify device performance.

## Priority · Full-quality 3D on inexpensive phones and PCs

Stephen prioritizes gameplay and visual polish over hitting exactly 60 FPS for now. Keep browser performance under regression test with full enemy counts. A lower-detail fallback does not satisfy this milestone. The low-end device should only need video decode and input if using remote rendering. Test both efficient client rendering and streaming. No paid infrastructure without budget approval.

Initial isolated localhost Chromium tests used WebGL disabled, 540×960 native llvmpipe software rendering and WebCodecs. A short early battle measured 29 FPS at 19.3 Mbps JPEG and 39.9 FPS at 1.31 Mbps H.264. H.264 averaged 28.1 FPS at 1.79 Mbps starting at 2048 enemies and 256 allies, decreasing as they fought. This is lossy video, a short sample and no WAN latency. The test WebRTC connection did not establish. No stream is published.

The [sustained streaming trial](../tools/bridge3d/BENCHMARK.md) supersedes early FPS estimates for dense scenes. The harness measures delivery to browser canvas with WebGL disabled, preserves 2,048 enemies and 256 allies and includes byte-level render comparisons. In this workspace source /workspace/scratch/measure-env for the extracted Xvfb and PyAV packages.

1. Improve the first minute of gameplay and readability. Both builds now show target durability, an incoming warning at two seconds, and manual and focus-loss pause. Both builds also group successive recruits and losses into brief counters, show the actual cache payout after the squad cap, and anchor tracers to enemy positions. Breaches no longer shift the surviving crowd sideways. A five-second warning leads into a twin-cannon 3D boss. HP and time to the line flank the center lane. Staggered ranks follow Vega by up to four ticks. At 256 recruits the lane highlight and side panels indicate center fire. Next make the squad’s contribution visible with muzzle flashes and tracers from real firing positions, then improve special ability feedback. Preserve the replay format.
2. Validate WebRTC ICE and transport with diagnostics, then measure input-to-display on actual hardware. Test hardware encoding, real loss and network jitter before a remote trial. Keep development servers private. Ask for a spending decision before provisioning paid infrastructure.
3. The fixed camera now draws 24 triangles per drone instead of 72. Three full-crowd frames matched the full mesh byte for byte in llvmpipe. Profile browser GPU time on hardware and reduce overdraw without reducing enemies. Verify replay parity and the HUD after changes.
4. Prototype the detailed rotating bust in neutral lighting. Keep the scale studies out of production. Test actual physical phones and desktop GPUs when available.

## Verified baseline

Run from the repository root with Godot installed. The existing scratch environment sets XDG_DATA_HOME, XDG_CONFIG_HOME and XDG_CACHE_HOME to /workspace/scratch/data, /workspace/scratch/config and /workspace/scratch/cache.

```sh
godot --headless -s tests/battle.gd
godot --headless -s tests/portrait.gd
godot --headless -s tests/readability.gd
godot --headless -s tests/reactions.gd
godot --headless -s tests/formation.gd
godot --headless --fixed-fps 60 -s tools/horde/benchmark.gd
```

Optionally append `-- /absolute/path/to/Vega-Sunset.glb` exported from the separate viewer. For on-screen timings omit both headless and fixed-fps flags. Each size warms up for 30 frames and measures 180. The native benchmark uses one MultiMesh of placeholder capsules and a simple looping formation. The initial headless run loaded the Sunset GLB and updated 128, 512, 1024 and 2048 transforms. At 2048 the median was 102 microseconds and p95 was 267 microseconds on this cloud machine. This measures CPU buffer preparation and submission only.

Headless formation update and 3D sync with 256 allies and no enemies measured 2 µs median stationary and 175 µs median switching lanes every 15 ticks over 600 samples. This excludes rendering.

Keep this handoff current as work lands. Keep private reports, recordings and screenshots outside Git and Relay.
