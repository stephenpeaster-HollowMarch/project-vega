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

### Live Web opening through first enemy arrival

Run `bash tools/bridge3d/opening_web.sh` with the bridge LFS assets,
Godot 4.7.2 and Web templates, Node with Playwright, Chromium and Python 3.
Set CHROME if Chromium is outside /usr/bin. The printed temporary directory
contains open-0.json and open-1.json. Never publish this instrumented export.
Recheck with `python3 tools/bridge3d/opening_report.py "$d"/open-{0,1}.json`.

Each 405 × 720 SwiftShader browser starts with fresh storage. The fixture
uses the normal menu and game clocks. It invokes the coin, pilot and start
actions directly, steers onto the weapon then to the left belt, and waits
until at least 3.5 simulated seconds after the calm period. The game
controls enemy counts and adaptive quality. Fullscreen and vibration are
stubbed. No frame capture, pixel hashing or console logging occurs during
the timed path. This measures a scripted run, not physical input latency.

Frames are labeled by the phase at the start of each interval. Each row
records phase, time between post-draw callbacks (µs), existing busy_us,
physics ticks, simulation seconds, recruits, live enemies, quality step,
time inside the main physics handler (µs summed over those ticks), and
time between rendering server pre/post draw signals (µs). The latter can
include rendering waits and is not a GPU timestamp. The original busy_us
also spans draw work and may be stale on frames with no physics ticks.
Report medians include stalls. For fewer than 20 samples nearest-rank
p95 is simply the peak. Neither synthetic slowdown nor software rendering
establishes physical phone performance.

The runner instruments the temporary copies of main.gd and sound.gd. It times
the first eight active gameplay ticks. The sections array sums µs per
call group in code order. Movement includes camera follow. Events includes
milestones, lesson checks, damage and result handling. This sample covers
the first eight ticks even when a faster browser spreads them across
several frames. Leave these probes out of shipped exports.
The nested battleStartUs timer surrounds the existing battle player's
first play() call. It is included in sound time. Timings include any
synchronous engine and browser work during that call. They do not measure
time until audible output. Headless Chromium has no user activation here.

#### 59cd572 opening trace

Chromium 156.0.8078.79 on SwiftShader, one fully instrumented run per
pilot. Both armed at 1.32 s, collected three pickups, faced live enemies
and stayed on quality step 0. Each first playing interval held eight ticks.

| Pilot | First playing interval | Main physics | Battle play() | Render span | First wave median interval |
|---|---:|---:|---:|---:|---:|
| Vega | 825.9 ms | 355.1 ms | 351.8 ms | 457.6 ms | 212.6 ms |
| Nyx | 1314.7 ms | 389.0 ms | 386.0 ms | 899.8 ms | 202.55 ms |

Battle simulation itself took 1.4 ms across those eight ticks for each
pilot. The audio resource was assigned during setup, yet the initial
play() call accounted for nearly all first-frame physics time. A previous
pair without the inner timer also spent 403.9 / 378.0 ms in sound.listen.
Next isolate Web sample registration from ordinary playback. Check total
launch time, menu responsiveness and audible continuity before changing
the audio path. Rendering remains a separate substantial cost.

#### Battle sample registration

Run `bash tools/bridge3d/opening_web.sh --audio`. This uses a single
instrumented export and four fresh browsers. Vega runs default then
early registration, Nyx runs in reverse order. Both opening modes now
permit autoplay because the script bypasses the browser's gesture handler.
Compare within this batch. Rerun the paired checks with
`python3 tools/bridge3d/opening_report.py --audio "$d"/open-{0,register0,register1,1}.json`.

The trial registers the existing battle stream after the main scene's
ready handler, before drawing the menu. Check registration before and
after setup and at wave arrival. Require active playback with a positive
playhead at the end. This cannot detect dropouts or verify audio fidelity.
First draw measures navigation through Godot's first post-draw signal.
The first unarmed timestamp adds subsequent engine frame intervals up
through that frame. These are approximate elapsed times on loopback,
including loading and software rendering. Neither measures display latency.

Chromium 156.0.8078.79 SwiftShader, game revision 59cd572, milliseconds.

| Pilot | Setup | Register | play() | First draw | Peak menu gap | First unarmed interval | Elapsed through first unarmed |
|---|---|---:|---:|---:|---:|---:|---:|
| Vega | default | 0 | 394.8 | 14622 | 664 | 1268 | 22912 |
| Vega | early | 614.1 | 48.5 | 13854 | 483 | 890 | 20238 |
| Nyx | early | 461.2 | 40.6 | 12218 | 659 | 854 | 19477 |
| Nyx | default | 0 | 431.3 | 10385 | 1480 | 1342 | 19693 |

Both pairs matched on pickups (three), arming (1.32 s), calm period
and quality step (0). Early registration shortened the first battle
frame in both pairs, but combined synchronous audio time increased by
267.8 ms for Vega and 70.5 ms for Nyx. First draw moved in opposite
directions. One run per condition cannot establish a net startup gain.
Keep this in the fixture. Next measure incremental decoding under load
and check underruns and loop continuity before considering any switch.

#### Streamed battle music under frame pressure

Run `bash tools/bridge3d/opening_web.sh --stream`. Both pilots use
the same single-threaded Web export with a fresh browser per run.
Only the fixture changes the battle player's playback type. The local
server instruments Godot 4.7.2's output worklet in memory for **both**
policies. It counts render quanta with insufficient mixed samples and
sends cumulative counters every 128 quanta. No audio data is captured.
Recheck with
`python3 tools/bridge3d/opening_report.py --stream "$d"/open-{stream0,0,1,stream1}.json`.

The window spans the first and last counter messages received after
entry to battle. Delivery can lag during a slow frame. Compare the
battle playhead to wall time from the first unarmed draw to the end
of capture. Playback starts before that draw. The worklet serves the
mixed stream path. Default registered samples use Web Audio buffer
sources separately, so a skipped mixer block does **not** establish
that a default sample dropped out. The probe cannot verify what a
listener hears or predict performance on a physical phone.

Chromium 156.0.8078.79 with SwiftShader on game revision 59cd572.
One trial per combination. Each pilot matched across policies for
arming time, pickups, calm period and adaptive quality.

| Pilot | Playback | play() ms | First unarmed interval ms | Playhead s | Wall s | Mixer skips |
|---|---|---:|---:|---:|---:|---:|
| Vega | stream | 0.6 | 677 | 1.38 | 14.05 | 90.8% |
| Vega | sample | 388.7 | 1228 | 11.11 | 13.27 | 90.9% |
| Nyx | sample | 388.8 | 1115 | 10.08 | 12.07 | 91.0% |
| Nyx | stream | 0.8 | 743 | 1.36 | 12.98 | 90.3% |

Keep sample playback. Streaming removed the synchronous registration
cost but the streamed playhead advanced only about one tenth of wall
time under this load. Sample playheads also lagged. Checking actual
output continuity requires separate testing.
