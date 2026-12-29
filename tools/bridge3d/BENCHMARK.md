# Breakwater streaming trial 01

## Result

Keep the shorter queue and test the veryfast preset on hardware. The constrained link recovered from 13.74 to 17.73 FPS while using less bandwidth than either ultrafast trial. Median input response fell from 1,055 ms on the baseline to 295 ms. The slower CPU preset reduced median RGB PSNR by about 0.2 dB. This remains below the performance goal. The next experiment should isolate hardware render, encode and network timing before buying capacity.

| Cap / RTT | Configuration | FPS | Frame ms p50 / p95 / p99 | Input ms p50 / p95 | Mbps | RGB PSNR dB median |
|---|---|---:|---|---|---:|---:|
| 8 Mbps / 30 ms | Baseline | 16.56 | 58 / 84 / 107 | 214 / 287 | 1.945 | 31.34 |
| 8 Mbps / 30 ms | Hidden faces removed, short queue | 19.20 | 51 / 72 / 106 | 197 / 225 | 2.121 | 31.35 |
| 8 Mbps / 30 ms | Same plus veryfast | 19.08 | 50 / 72 / 96 | 194 / 218 | 1.264 | 31.09 |
| 2 Mbps / 80 ms | Baseline | 16.41 | 49 / 138 / 221 | 1,055 / 1,622 | 1.734 | 31.32 |
| 2 Mbps / 80 ms | Hidden faces removed, short queue | 13.74 | 59 / 163 / 227 | 353 / 456 | 1.587 | 31.30 |
| 2 Mbps / 80 ms | Same plus veryfast | 17.73 | 49 / 128 / 181 | 295 / 418 | 1.200 | 31.13 |

[Session metrics](results-01.jsonl) include 40 measured responses per run except the constrained baseline, where only 21 transitions completed and 19 input slots were skipped waiting for the previous response. Worst observed serialization backlog dropped from 1,565 to 212 ms on that profile. One trial per configuration gives directional evidence only.

## Geometry follow-up

A triangle-count assertion exposed near-zero components in box normals. The original optimized trial retained 60 triangles on each reverse-facing ally on this renderer. The orthographic camera used 24 triangles on both teams. The perspective build retains both side faces (48 triangles) and passed all three frame comparisons against the full mesh. The timing table predates that fix and the new boss. After both changes, all three full-crowd frames still matched their full-geometry counterparts byte for byte on llvmpipe. Restore full geometry for rotating units, camera changes or shadows.

## Reproduce

Use Linux, Godot 4.7.2, Mesa, Xvfb with xvfb-run, Python 3.12 with av 16.1.0 (libx264), numpy 2.3.5 and aiohttp 3.14.5. Install Playwright 1.62.1 for Node 24 and set CHROME if Chromium is outside /usr/bin/chromium. This run used Chromium 156 with WebGL disabled. Keep ports 19761 and 19763 free on the loopback interface. Never expose these development listeners externally.

From tools/bridge3d run

```sh
stage=$(bash prepare-measure.sh)
bash compare.sh "$stage"
python3 measure.py "$stage" 30 > /tmp/bridge-results.jsonl
python3 measure.py "$stage" 30 --encoder-only >> /tmp/bridge-results.jsonl
```

The isolated staging project does not update the playable exports. Each run starts a native Godot session under Xvfb. The fixture executes the real battle tick, restores 256 allies and fills all 2,048 enemy slots on every tick with wrapping motion. This exaggerates crowd overlap. A normal game gradually clears the bridge. The fixture does not model player difficulty or final art.

## Measurement definitions

- Four primary runs and two follow-up runs include two seconds of warmup followed by 30 seconds of sampling. A 390 × 844 touch viewport displays a 540 × 960 stream. All processes share a four CPU core quota and use software rendering and encoding. No physical phone or remote GPU was involved.
- Frame intervals measure time between decoded frames drawn to canvas, including browser scheduling. They exclude physical screen presentation. FPS includes stalls.
- The test alternates the two outside lanes via the browser input handler. It samples green channel differences between two unobstructed deck patches after each draw. Response time starts before sending the command and ends at the first decoded frame showing the correct highlight. It excludes touch hardware and panel scanout. Only one request is outstanding. Attempts still waiting at the next 750 ms slot count as missed windows. Pending events at cutoff are reported separately.
- The emulator delays messages by half the configured RTT each way and serializes the video payload at the link cap. The 80 ms profile adds one extra RTT of ordered delivery delay per 128 KiB to model periodic retransmission stalls. It does not synthesize IP packet loss, real radio jitter, TCP congestion control, or Wi-Fi handoffs.
- The baseline bounds simulated serialization debt at 1.5 seconds before skipping incoming raw frames. The optimized configuration starts skipping at 45 ms. A single large encoded packet can exceed either threshold. Encoded H.264 dependencies are kept intact. The experiment also omits back and edge faces of rigid drones under the fixed orthographic camera, from 72 to 24 triangles per drone. Do not reuse that optimization with a rotating camera or shadow map.
- Same x264 settings in the primary four runs, CRF 17, baseline, ultrafast, zero latency, two encoder threads and YUV 4:2:0. Payload excludes network overhead. The follow-up changes only the optimized preset to veryfast. Offline quality compares decoded H.264 with the original uncompressed RGB viewport every twentieth encoded frame, including warmup. RGB PSNR describes compression error only. It cannot certify visual equivalence, clarity in motion, browser color conversion or high-end character quality.
- The optimization combines geometry and queue changes. Compare the cleaner link first where the queue threshold rarely activates. Repeat on dedicated hardware before interpreting small differences.

## Geometry and parity checks

Three fixed frames with 2,048 enemies and 256 recruits were byte-identical before and after hidden-face removal. The frames cover left, center and right, with the boss present on the third. This checks the uncompressed image on llvmpipe and does not certify other renderers. The optimized stage also matched all 366 sampled simulation checkpoints and all three replay outcomes. The preview now defaults to the optimized geometry. Pass `--baseline` after the Godot argument separator to restore all faces. The measurement script selects this explicitly for its baseline.

## Hosting and transport

[AWS G4 specifications](https://aws.amazon.com/ec2/instance-types/g4/) list one NVIDIA T4, four vCPUs and 16 GiB for g4dn.xlarge, with NVENC support. Treat this as an example trial class. A hardware test should render directly to GPU surfaces, use a hardware encoder without CPU readback where supported, and measure render, encode, transit and decode times independently. The prototype copies 1.56 MB of raw RGB per frame through loopback, about 93 MB/s at 60 FPS per player before additional memory copies. Do not send this raw stream over the internet.

At an illustrative $0.53 per instance-hour and a marginal $0.09 per GB of outbound data, a 2 Mbps stream uses 0.90 decimal GB/hour and costs roughly $0.61 per player-hour with one active player per instance. At 8 Mbps it uses 3.60 GB/hour and costs about $0.85. Four simultaneous players on one fully occupied instance would bring those estimates to $0.21 and $0.46 per player-hour **if** the instance can sustain four sessions. Session density is unverified. These are scenario calculations, not quotes. Recheck regional pricing, idle time, free allowances, billing units, egress tiers, relay costs, IP, storage and traffic overhead. The [AWS US East transfer price list](https://pricing.us-east-1.amazonaws.com/offers/v1.0/aws/AWSDataTransfer/current/us-east-1/index.json) lists the first paid tier at $0.09. See [on-demand pricing](https://aws.amazon.com/ec2/pricing/on-demand/) for allowances. No hosting was purchased.

WebSocket delivery can delay every later frame behind one lost packet. The earlier WebRTC experiment reached signaling but did not establish media. Collect selected ICE candidate pairs, connectivity check results and codec negotiation diagnostics before attributing the failure. Test direct UDP, TURN fallback, congestion control and frame age under loss. Require authenticated sessions, isolated game processes and a disconnect timeout before any remote pilot.

## Physical acceptance plan

1. Start with a low-cost 60 Hz Android phone with hardware H.264 decoding and a Windows PC with integrated graphics. Include Safari on an older supported iPhone. Record exact device, browser version, codec capability, resolution and power mode.
2. Run the same deterministic route and stress scene on each device for 15 minutes after warmup, on Wi-Fi and cellular. Measure actual RTT, jitter, dropped frames, throughput, reconnects, battery and thermal throttling. Repeat with 30/80/150 ms RTT and 0/1/3% loss on an isolated network emulator. Test orientation changes, multitouch steering, ability taps and feedback overlays.
3. Record high-speed video of finger or key press and the first visible lane change, then compare with instrumented timings. Use at least 100 input samples per profile. Proposed engineering targets are 60 unique FPS with p95 frame interval below 20 ms and p95 input-to-display under 120 ms on the nearby server profile.
4. Compare compressed and native captures at the same frame, including braid, orange mesh, cannon vents, dense red enemies and HUD text. Compare at normal viewing size on both screens. Require human review alongside objective metrics. Preserve enemy counts, character detail and effects. Record failed profiles and adjust delivery or hardware before making a support claim.

## Crowd transform cost

From the project root, run the real bridge scene with the headless renderer.

```sh
stage=$(bash tools/bridge3d/prepare-measure.sh)
godot --headless --path "$stage" -s stage/render_cost.gd
```

The fixture repeats three frozen states with 2,048 enemies and 256 stationary recruits. Each phase warms up for 30 updates and samples 180 calls to the bridge sync routine. Recovery keeps the Repulse offsets and sets the ability timer to zero. The simulation clock stays frozen, so these timings exclude simulation, new spawns, cold cache, rendering and network costs.

| Phase | Previous median / p95 µs | Cached median / p95 µs |
|---|---:|---:|
| March | 1919 / 2836 | 336 / 686 |
| Repulse | 2395 / 5343 | 980 / 1815 |
| Recovery | 2369 / 3986 | 891 / 1773 |

Single runs on the same cloud workspace with Godot 4.7.2. The previous run used b7ed5e0. The cached version stores one float per enemy ID encountered, reuses columns across retries and computes depth directly into the instance buffer. The fixed-length mission bounds cache growth. Revisit the cache before adding endless waves.

## Full-army Overdrive browser regression

Run `bash tools/bridge3d/overdrive.sh` on Linux with the matching Godot Web release template, Node, Playwright and Chromium. Set CHROME to override /usr/bin/chromium. This creates an isolated export in build and serves it on an ephemeral loopback port. Never publish the fixture. It disables saves, replenishes 2,048 enemies and 256 recruits after each tick, and sustains Vega’s ability. The timed renderer remains 3D.

The browser uses Chromium SwiftShader at 405 × 720 CSS pixels with the 540 × 960 game viewport. Four blocks run with impact effects on, off, off, on. Each discards ten frames and records 24 Godot frame-post-draw intervals. The control clears sampled kills before drawing, preserving the battle, volleys and tracers. The runner checks full counts, active ability, impact history and fragment visibility before accepting samples. The output includes raw microseconds and nearest-rank median/p95 milliseconds.

This is a synthetic software rasterizer stress test. It measures whole frame intervals, including catch-up simulation and fixture work. It cannot isolate GPU time, measure input latency, or predict a physical phone’s performance. Run multiple trials before attributing small differences to any one effect.

Chromium 156.0.8078.79, Godot 4.7.2, one trial per build, 48 samples per mode. The first run overlapped other tests. Compare within each row only.

| Build | Control median / p95 ms | Hits median / p95 ms |
| --- | ---: | ---: |
| 703eda6 sparks | 459.2 / 607.0 | 488.1 / 664.0 |
| Sparks and 3D armor | 433.8 / 482.7 | 431.8 / 510.4 |

Both modes were very slow. Disabling the impact visuals alone did not restore responsiveness. The armor trial showed similar medians and a slower tail with hits. Next separate the cost of crowd geometry, simulation catch-up and software rasterization in isolated fixtures before changing game quality.

### Opening simulation and conveyor pricing

From the repository root with Godot 4.7.2 and the bridge LFS assets
available, run the same probe in each checkout. Copy opening_cost.gd into
tools/bridge3d first if the baseline predates the probe.

```bash
mkdir -p build
stage=$(bash tools/bridge3d/prepare.sh)
cp tools/bridge3d/opening_cost.gd "$stage/tests/"
godot --headless --path "$stage" --import
godot --headless --path "$stage" -s tests/opening_cost.gd
xvfb-run -a godot --path "$stage" --audio-driver Dummy --resolution 540x960 \
  -s tests/opening_cost.gd -- --pixels
```

Vega takes the left belt and Nyx the right. Each run advances 1,440 fixed
ticks per pilot, including enemy arrival. Compare state lines and the 18
frame hashes on the same renderer. CPU timing samples only the calm
opening after 31 warmup ticks. Tick plus follow includes battle updates,
formation and camera tracking. The separate belt sample averages 32
advances at unchanged time and squad size, emphasizing repeated work.
It uses its own conveyor. These are CPU measurements, not device FPS.

Four paired headless runs against 272d583 (AB, BA, BA, AB) yielded
median-of-run-medians of 64.5 → 45 microseconds for tick plus follow
and 26.02 → 9.03 microseconds for the isolated belt. All state fingerprints
and 18 software OpenGL frames matched. Run tests/conveyor_prices.gd to
exercise 5,400 ticks of difficulty changes, full squads, traps, damage,
reopening, explicit price overrides and scaled pricing toggles.
