# Nyx simulation cost

Run `bash tools/phone-profile/specials/run.sh build/boot508` from the
worktree with the disposable 542048b bridge stage and Godot 4.7.2.
Only the generated probe and log in build/ are written. The candidate
changes the loaded script text in memory. Move the well-open and landing
test outside the march loop in Battle.tick. Neither value can change
while that loop updates the threat positions. Leave tick_well intact.

## Local headless measurements

A fixed 60 Hz battle starts at ten seconds with medium difficulty.
Reseed the crowd to 420 and squad to 60 at tap after a one-second lead-in.
Allow normal spawns and shooting through two seconds after the blast.
Each trial measures Battle.tick plus activation on frame zero. Check
serialized positions, identifiers, gaps, repulse offsets, kills, squad,
health, charge, boost, well timestamps and result against the first
stock run every frame outside the timer. These fields matched for all
532 ticks. This is a synthetic simulation test with no stage, GPU,
browser, audio or physical phone.

Alternate stock and candidate order, then time a separate subclass with
nested function timers. Skip the first triplet. Take the median of seven
trials for each frame. Two independent runs gave the following times in
microseconds.

| Metric | Stock | Candidate |
|---|---:|---:|
| Median across frame medians | 90 / 92 | 41.5 / 43 |
| Tap through frame 350 | 92 / 94 | 48 / 49 |
| Blast frame 351 | 347 / 278 | 227 / 333 |

The steady saving is about 0.05 ms here. Blast results vary in direction.
At the blast, live raiders dropped from 262 to 27. Instrumented tick_well
took 247 / 226 µs including burst_well at 217 / 196 µs, itself including
repel at 51 / 52 µs. The other consistent peak was the fixture's first
tick. The third-ranked frame varied. Keep these timings separate from
full frames and validate on Web before prioritizing the change.

For isolated scaling, hold the well open for 100 pull calls at a fixed
age, then call burst_well once. Exclude the first of 21 trials per size.
Both queued slots and swallowed counts increase together.

| Queued | Swallowed | Median pull µs | Median burst µs |
|---:|---:|---:|---:|
| 60 | 56 | 7–8 | 49–50 |
| 120 | 111 | 14–16 | 75–98 |
| 210 | 194 | 24–28 | 137–167 |
| 320 | 295 | 38–40 | 195–224 |
| 420 | 387 | 51–52 | 273–327 |

## Browser submissions

Use the disposable stage described above. Run only one export at a time.

```bash
bash tools/phone-profile/combat/build.sh build/boot508 nyx
# Assign out to the directory printed by the builder
CHROMIUM=/usr/bin/chromium node tools/phone-profile/combat/run.cjs "$out/web" nyx >"$out/web.json"
node tools/phone-profile/specials/test-web.cjs
python3 tools/phone-profile/specials/web.py "$out/web.json"
```

This uses the original battle script, formation, 3D bridge, well and
bolts with the arcade gradient. Six warm-up draws precede the lead-in.
The squad has 60 recruits at activation. The stage's existing
ALLIES_SHOWN limit is 24. Raider slots include gaps until the simulation
retires them. The probe does not change either policy. HUD, sound, input,
screen shake and other main-scene layers are outside this fixture.

The script columns are elapsed microseconds within the tick (including
activation), formation plus bridge sync, and well setup (including
projection). Their sum excludes deferred canvas drawing, driver work
after setup and presentation. A long interval can include scheduling,
garbage collection or waits. Do not interpret it as exclusive CPU time.

WebGL counters span each measured step through frame_post_draw.
Draw counts cover arrays and elements including instanced calls.
Instances count submissions across passes. Buffer bytes count data
supplied to bufferData and bufferSubData by target, including typed
array offsets and lengths. Numeric size-only storage requests are
separate. These are API payloads, not measured bus traffic. Texture
calls count uncompressed image and subimage calls without estimating
their byte sizes. Link calls are program requests. Blits alone cannot
identify which passes read the screen.

### First Chromium SwiftShader capture at 270×480

All 532 draws of the fixture completed. The following are per-frame
medians, except the individual peak and blast rows. Array and uniform
refer to WebGL buffer targets 34962 and 35345. Columns use independent
medians and may not sum to the median total.

| Frames | Draw calls | Array bytes | Uniform bytes | Script ms |
|---|---:|---:|---:|---:|
| −60 to −1 | 27 | 53,888 | 8,672 | 3.6 |
| 0 to 119 | 86 | 89,664 | 9,744 | 3.55 |
| 120 to 159 | 148 | 119,920 | 9,744 | 2.9 |
| 160 peak | 326 | 206,816 | 9,744 | 2.4 |
| 160 to 350 | 111 | 100,768 | 9,744 | 2.7 |
| 351 blast | 30 | 70,400 | 9,744 | 4.3 |
| 352 to 401 | 30 | 60,160 | 9,744 | 2.85 |
| 402 to 471 | 27 | 53,888 | 8,672 | 2.8 |

At frame 160, array writes rose to 303 from 122 one frame earlier.
Frames 160 and 161 had 309 instanced calls each. New program links
occurred only at tap (3) and frame 20 (5). Investigate the additive
bolts first. Their opening burst draws three antialiased polylines
per branch, including forks. Attribution requires a separate draw
trace because other stage work also changes at landing.

The three longest measured script intervals were frame 19 (35 ms,
32.6 in tick), −5 (21.8 ms, 21.2 in sync) and 348 (18.5 ms, 17.8
in sync). One software run cannot establish the underlying causes or
phone performance. At blast the live count fell from 262 to 27.

## Vega repeat activation

Use the browser instructions above with `vega` in place of `nyx` for
both build and run. Analyze with
`python3 tools/phone-profile/specials/vega.py "$out/web.json"`.
The harness retains the stage, dark-world overlay and browser context.
Each pass starts a fresh seeded battle and formation, includes six
unmeasured warm-up draws and records frames −60 through 420 inclusive.
A disposable copy of bridge.gd times the surge, swarm and allies calls
inside sync. Do not sum those three again with sync. The shared JSON
field `well` records overlay setup, here dark_world.show_at. Timers
can round short intervals to zero. No HUD, sound or title overlay runs.

The checker compares the crowd and squad counts, overlay visibility
and lightning instance counts on every corresponding frame. It also
counts links, texture creations and uploads independently. The last
two buffer counters match ARRAY_BUFFER payload lengths of 49,152
and 1,536 bytes. These are the expected sizes of the 1,024 × 12
float raider buffer and 24 × 16 float ally buffer in bridge.gd.
Equal sizes alone cannot identify the owner of a particular upload.

### First paired capture on Chromium SwiftShader

All 481 corresponding samples agreed on the checked state, draw counts,
instances, buffer bytes by target and blits. The first tap alone issued
11 program links, one texture creation and four extra texture image calls.
The remaining 160 texture calls per pass matched frame for frame.
The probe counts WebGL requests, so it cannot infer file reads, unique
shader sources or GPU completion time.

| Measurement | First | Repeat |
|---|---:|---:|
| Tap script ms | 6.2 | 3.0 |
| Tap overlay setup ms | 1.9 | 0.4 |
| Active median script ms | 3.1 | 2.8 |
| Active median surge sync ms | 0.1 | 0.1 |
| Active median draws | 33 | 33 |
| Active median buffer bytes | 77,568 | 77,568 |

Both passes had 300 active ticks. Before activation the median was 27
draws and 62,560 bytes. Each of the 962 samples contained exactly one
array write of each expected crowd buffer size, totaling 50,688 bytes
even when the live count fell. Trace buffer identities before changing
allocation or update policy.

The three longest script intervals per pass were inside stage sync.
Times below are inclusive milliseconds. Other includes uninstrumented
sync work. Scheduling pauses may occur inside any timed region.

| Pass | Frame | Script | Sync | Largest measured part or remainder |
|---|---:|---:|---:|---|
| First | 30 | 20.9 | 20.2 | Other 19.1 |
| First | 216 | 18.1 | 17.5 | Allies 16.2 |
| First | 222 | 14.4 | 14.0 | Other 11.7 |
| Repeat | 183 | 20.2 | 19.6 | Surge 17.3 |
| Repeat | 85 | 14.7 | 14.0 | Swarm 12.3 |
| Repeat | 187 | 13.4 | 12.1 | Surge 10.2 |

These peaks did not coincide with new links. The data support checking
first-use shader readiness separately from ongoing sync spikes. No
physical phone timings or isolated stall cause were established.

## Identify recurring instance uploads

Use `buffers` instead of `nyx` for the combat build and runner. Run
`python3 tools/phone-profile/specials/buffers.py "$out/web.json"`.
This is a separate identity check. All simulation steps run at 60 Hz.
Stage sync and rendering are sampled every sixth tick plus selected
boundaries. Do not substitute these samples for continuous timings.

For each frame the script copies candidate array writes at upload time
and compares the entire raider array and all 24 squad transforms
(first 48 bytes of each 64-byte record) after drawing. It
also follows ARRAY_BUFFER bindings, vertex attribute pointers, divisors
and enabled attributes per VAO. The checker requires a matching buffer
used by an instanced draw with the expected count. The JSON retains
numeric IDs and counts only. Instance bytes include all writes to
buffers used by enabled instanced attributes during that sample.
Other array bytes are the remaining ARRAY_BUFFER writes. Uniform bytes
are counted separately. Tail bytes cover the unused raider capacity
after visible_instance_count. Dead slots inside the submitted range
are excluded from the tail estimate.

### Chromium results, 189 sampled frames

All samples matched the same two buffer identities across both heroes.
Every squad record's transform matched. The only float positions with
differences were 14 and 15 (zero-based) within custom data. The checker
does not assume a representation for those fields. Run
`node tools/phone-profile/specials/test-buffers.cjs` for positive and
negative matching checks.

| Phase | Instance bytes | Other array | Uniform | Total | Unused raider tail |
|---|---:|---:|---:|---:|---:|
| Vega lead | 53,888 | 0 | 8,720 | 62,608 | 28,752 |
| Vega active | 75,520 | 0 | 9,776 | 85,296 | 40,848 |
| Nyx lead | 53,888 | 0 | 8,848 | 62,736 | 28,680 |
| Nyx active | 70,528 | 30,024 | 9,920 | 110,904 | 37,056 |
| Nyx frame 160 | 102,272 | 104,544 | 9,744 | 216,560 | 39,360 |

Columns are independent medians except for frame 160. Every row includes
49,152 raider bytes and 1,536 squad bytes in the instance column. At the
Nyx blast only 27 were alive but 250 slots were submitted. Sizing by
live count would omit survivors. The largest observed slot count was
441. A 512-slot initial allocation with existing growth would save
24,576 bytes per upload within that range. Before adoption, test crossing
512 slots, allocation hitches, depth passes and parity against full-size
runs. This estimate is for API bytes only. No runtime changes were made.

## Fullscreen passes

Build the same `buffers` pack. Run the browser command with `screen` as
the last argument and pass its JSON to `specials/screen.py`. The trace
records framebuffer transitions at draws, copy-region uniforms, bound
color attachments, multisample storage requests and blit arguments.
A bound texture can be unused. Classification also requires the copy
program's two normalized rectangles and the return to the resolved FBO.
Pass records group consecutive draws targeting the same FBO.

In Chromium SwiftShader at 270×480, Godot Compatibility with 4× 3D MSAA,
all 189 samples had one color+depth resolve from a four-sample target
and one final color transfer to the default framebuffer. Both blits use
the whole viewport. The intervening display draw flips Y. The 57 inactive
samples had no screen copy. All 55 active Vega samples and 77 active Nyx
samples added exactly one full color copy draw and a return to the main
target for the effect. This includes Nyx's charge and shockwave. Counting
only blitFramebuffer would miss the copy. No extra MSAA resolve occurred.

For each active sample the extra copy covers 129,600 pixels. At RGBA8
that represents 518,400 bytes of color each way before the effect reads
it. At 720×1280 the corresponding figure is 3,686,400 bytes each way.
These are logical sizes, not measured GPU traffic or phone timing.

### Engine cross-check

Line numbers refer to the [4.7.2-stable source](https://github.com/godotengine/godot/tree/4.7.2-stable/drivers/gles3).

- rasterizer_scene_gles3.cpp 3030–3041 resolves color and depth.
- rasterizer_canvas_gles3.cpp 429–436 requests an uncached screen texture
  with an empty region. Line 529 dispatches the copy.
- storage/texture_storage.cpp 3657–3689 expands an empty region to the
  full target and calls copy_to_and_from_rect.
- effects/copy_effects.cpp 172–181 sets both rectangles and draws a quad.
- rasterizer_gles3.cpp 439–469 handles the display quad. The final Web
  transfer is observed separately at the WebGL boundary.

### Local work worth testing

Keep the full copy for parity. Nyx's lens samples displaced coordinates
even outside the disc, then global violet tint, flash and glow extend
beyond it. In src/well.gdshader 64–78 only the streak noise and its
angle calculation are candidates for a local branch. The band is
intended to vanish outside elliptical distance 2.7r. At radius 112
the unclipped ellipse spans about 21% of the 540×960 layout. Keep
the exponential glow and displaced sample outside that branch. Check
reversed smoothstep edge behavior and exact pixel parity before relying
on this bound. Divergence may erase any savings on mobile GPUs.

Vega's src/dark_world.gdshader 17–20 samples the original pixel. The
expanding edge extends 46 layout pixels beyond reach. An early return
of the original sample outside reach + 46 could skip the color math
during entry, subject to the same parity checks. Reach grows to 1,308
at 0.575 seconds (30 + 2300t² + 900t), already beyond a 540×960
diagonal. Most of the five seconds still needs the full effect.
Neither proposal changes production code or promises a speedup.

### 571.3 Crowd capacity crossing

Use the disposable boot508 stage at 542048b. The allocate, sync_swarm,
interlock and soldier functions match 5efc092. This test substitutes
only the starting enemy capacity in a copied bridge script. It uses
the existing growth rule, Vega, 24 visible recruits, active flame and
explosions and the shared enemy depth pass. Run from the repo root.

```bash
bash tools/phone-profile/combat/build.sh build/boot508 growth
# Set out to the printed directory
TMPDIR=/dev/shm CHROMIUM=/usr/bin/chromium node tools/phone-profile/combat/run.cjs "$out/web" growth >"$out/growth-control"
python3 tools/phone-profile/specials/growth.py "$out/growth-control"
```

**Hold the 512 change.** The checker intentionally exits nonzero on
any pixel mismatch. Two independent runs reproduced identical hashes
per configuration on Chromium SwiftShader at 270 × 480. An additional
1024 control matched all nine original frames. Both passes drew the
expected number of instances from the same verified upload. The live
transform bytes and draw counts matched at every step. The captured
RGBA frames diverged after growth, so visual parity failed. Each
comparison uses a full frame of 129,600 pixels.

| Enemies in order | Enemy upload bytes, original / test | Changed pixels |
| --- | --- | ---: |
| 420, 511, 512 | 49152 / 24576 | 0 each |
| 513 | 49152 / 49152 | 19436 |
| 514 | 49152 / 49152 | 19447 |
| 420 | 49152 / 49152 | 0 |
| 1024 | 49152 / 49152 | 21754 |
| 1025 | 98304 / 98304 | 0 |
| 420 | 98304 / 98304 | 0 |

Total array uploads fell from 95360 to 70784 bytes until the first
growth, then stayed equal. At 513 the test also allocated 49152 bytes.
Both allocated 98304 at 1025. There is no shrink on return to 420.
These are API byte counts, not a frame time estimate. Next isolate
color and depth contributions and compare draw ordering around the
reallocation before considering any production change.

### Locating the growth mismatch

The growth runner also logs program order, draw arguments, target and depth
write state. To inspect the color buffer and the first active instanced
attribute's buffer around both crowd draws, use the same fixture:

```bash
GROWTH_READBACK=1 TMPDIR=/dev/shm CHROMIUM=/usr/bin/chromium \
  node tools/phone-profile/combat/run.cjs "$out/web" growth >"$out/order-format"
python3 tools/phone-profile/specials/order.py "$out/order-format"
```

The optional diagnostic uses the fixture's two indexed 12-element draws
with at least 420 instances. It resolves multisampled color into a
temporary same-format target and restores the prior bindings. Synchronous
reads invalidate timing comparisons. The hashes measure color only,
including around the depth pass. They do not measure depth values.

The tracked order matched across all nine samples. All four readbacks
per sample matched the live transform bytes, and final hashes matched
the uninstrumented control file for all three pages. At 513, 514 and
1024 enemies color matched just before draw 26 and differed immediately
after it, before depth-writing draw 27. No change to depth ordering is
warranted. Keep the 1024 start. Inspect attribute layout and index/vertex
bindings after growth before proposing any further change.
