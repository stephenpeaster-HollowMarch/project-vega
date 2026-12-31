# Repeat-session shader check for boss entrances

Use the disposable 542048b Web stage from the boot fixture with Godot
4.7.2. Its early_shaders.js is byte-identical to eb94abb. The builder
temporarily redirects the scene in that disposable stage and restores
it on exit. Do not run another export there concurrently.

```bash
git show eb94abb:tools/bridge3d/early_shaders.js >build/early.js
bash tools/phone-profile/combat/build.sh build/boot508
# Set out to the printed directory
CHROMIUM=/usr/bin/chromium node tools/phone-profile/combat/run.cjs "$out/web" build/early.js >"$out/rows"
python3 tools/phone-profile/combat/check.py "$out/rows"
```

A single Chromium context loads three fresh pages on one loopback
origin. The first records program sources. Both following pages receive
the same saved list, one with early submission off and one with it on.
This controls shader history but bypasses production IndexedDB persistence.
The scripted bridge starts with Vega and 60 recruits, no enemy swarm,
and six stage frames before the simulated menu boundary. Allow 600 ms
plus 120 ms per late program before sampling. Each boss is set directly
at 0.2, 1 and 4 seconds after its entrance. This isolates pose rendering
from live combat, sound, input, special attacks and progression.

Each measurement runs from before sync to post-draw, then reads RGBA8
pixels for comparison. Readbacks serialize GPU work and affect subsequent
timing. SHA-256 covers all 270×480 pixels, including alpha. The script
checks for nine distinct samples and exact corresponding frame hashes.
Reported waits are the helper's miss_ms, which covers linking through
the status check and excludes earlier shader compilation. Software
renderer times here are diagnostics only.

## Initial pair

| Sample | Plain misses | Early misses | Plain / early miss_ms | Plain / early submit ms |
|---|---:|---:|---:|---:|
| Dreadnought 0.2 s | 5 | 0 | 9.3 / 0 | 70.4 / 62.5 |
| Thresher 1 s | 5 | 2 | 14.6 / 3.6 | 383.8 / 180.5 |

The other seven samples included no new links. All nine matched the
training page byte for byte in both comparisons. Initial misses before
the pose sequence were 158 plain and zero early. Two misses are not an
estimate of how often these occur on a phone. Submission time includes
unrelated work and a single pair cannot demonstrate a speedup.

For the diagnostic repeat set POSE_DELAY=6000 on the Node command.
The capture hook now also records the position in the saved list for
each missed request and how often the same key has been requested.
A negative index means the key was absent. Searching the list adds
instrumentation cost on the enabled page, so use this for attribution,
not speed comparisons.

The longer diagnostic repeat reported ten trained late programs. The
control missed all ten, while early submission hit all ten, with zero
initial or late misses. The same nine frame hashes matched. This is
consistent with timer scheduling affecting coverage, but the two runs
also differ in instrumentation and system load. Do not add waiting time
to the game. Check the submission queue at the time combat starts.
Thresher at 1 s still took 185 ms to submit versus 183 ms in the control
despite five hits, so profile non-link work separately.

## Shield films

For the same prepared stage, use the films argument and the new output
folder. The builder hard-links the unchanged Web runtime beside a new
pack to limit temporary storage. Keep the generated runtime files read-only.
The two temporary stage edits are restored when the builder exits.

```bash
bash tools/phone-profile/combat/build.sh build/boot508 films
# Set out to the printed directory
CHROMIUM=/usr/bin/chromium node tools/phone-profile/combat/run.cjs "$out/web" build/early.js >"$out/films"
python3 tools/phone-profile/combat/check.py "$out/films"
```

The probe prepares ten shield players during twelve gun-phase frames.
That work occurs before the simulated menu boundary, so it does not
count as late work here. The probe enters the sword phase once and
overrides only the film choice in the disposable copy, playing each
shield clip at normal speed in SHIELDED order. No attack choreography
or tap input is simulated. Each interval includes the clip change and
all draws until playback passes 30 ms, the correct video texture is
bound and the quad is visible. Elapsed time spans multiple frames and
does not isolate the decoder or represent one frame's cost. Each
comparison requires identical callbacks, playback position (rounded
to six decimals) and full framebuffer hash across three pages.

### Initial film run

The standard window used 600 ms plus 120 ms for each of 11 late
programs on the comparison pages. Learning and plain each recorded
163 initial misses and 11 late misses. Early recorded zero initial and
six late misses. All six were first requests for saved entries 168–173
(zero-based), the tail of the list. All late misses occurred in rise2.
No other clip triggered another miss. This pattern is consistent with
the staggered queue still running when the first draw needs the programs.

| Clip | Callbacks | Plain / early elapsed ms | Plain / early miss_ms |
|---|---:|---:|---:|
| rise2 | 3 | 875 / 1093 | 23.5 / 12.3 |
| guard | 4 | 423 / 339 | 0 / 0 |
| march | 4 | 338 / 449 | 0 / 0 |
| chop | 4 | 318 / 701 | 0 / 0 |
| sweep | 4 | 362 / 499 | 0 / 0 |
| charge | 4 | 404 / 377 | 0 / 0 |
| wait | 4 | 352 / 393 | 0 / 0 |
| lift | 4 | 332 / 471 | 0 / 0 |
| drop | 4 | 368 / 353 | 0 / 0 |
| shatter | 4 | 357 / 459 | 0 / 0 |

All ten sampled frames matched, at 33.333 ms into rise2 and 50 ms into
the other clips. Timing includes software rendering and extra diagnostic
work on the early page. These data do not show a playback speedup.

The diagnostic repeat with POSE_DELAY=6000 counted raw link submissions
before the first film. Plain submitted 163 and missed 11 at entry. Early
submitted 174 and hit all 11 at entry. All ten hashes matched across
all six pages. Even with no misses, rise2 took 1299 ms over three draws
versus 1255 ms plain. Measure queue progress on real hardware and
separate decode from drawing. Do not insert a delay based on this test.

## Elemental attacks and payout

Pass `effects` after `build/boot508` to build.sh, then run the same Node
and Python commands with the new output directory. This fixture invokes
the stage and attack overlay directly. It supplies ten hit positions,
checks the fire jet, lightning hit window, score text, 820 coin instances
and three visible gates. Each state advances twice by 1/60 s. The second
frame checks immediate reuse. The sequence shares programs, so zero
misses for lightning after fire cannot predict starting with lightning.
The payout jumps between timestamps and does not measure sustained FPS.

Chromium with SwiftShader, 270×480, default delay of 4680 ms on the
two comparison pages. Every sampled frame matched across all three pages.

| First frame | Misses plain / early | Link wait ms plain / early | Sync through post-draw ms plain / early |
|---|---:|---:|---:|
| Fire | 17 / 5 | 26.2 / 7.5 | 357 / 663 |
| Lightning | 0 / 0 | 0 / 0 | 43 / 18 |
| Score | 6 / 6 | 9.5 / 9.8 | 104 / 176 |
| Coins | 11 / 11 | 17.2 / 29.2 | 237 / 367 |
| Flood | 0 / 0 | 0 / 0 | 7 / 15 |
| Gates | 0 / 0 | 0 / 0 | 23 / 8 |

Every second frame had zero misses. Early submission reached 170 links
at entry, including 158 startup links. The 22 misses were all first
requests for saved entries 170 through 191 (zero-based). The nominal
120 ms spacing underestimates real queue time here. Counting submissions
at first use is more informative than estimating them from wall time.

For a diagnostic repeat, prefix the Node command with
`POSE_DELAY=16000 POSE_TRACE="$out/trace.json"`. The optional Chromium
trace covers only the early page and requires a fresh local file. Keep
it out of Git. Markers `pose-start-N` and `pose-end-N` bracket each
zero-based sample before readback. Tracing adds overhead.

With the longer diagnostic delay, all 192 submissions preceded entry.
All 34 late requests hit and the 12 hashes matched across all six pages.
First fire still measured 636 ms on the traced page versus 296 ms on
the untraced plain page. One FireAnimationFrame spanned the entire
marked interval. This trace cannot separate engine, driver and probe
costs. Only the early page searches the saved shader list on each link.
Do not infer a phone stall cause, speedup or production delay from this.

## Restarting Chromium with matched shader histories

Set `POSE_PERSIST=1` on the Node command for each of the default,
`films` and `effects` builds. Use a writable TMPDIR with space for
three disposable Chromium profiles. The runner creates its own fresh
directory and removes it on exit. No personal browser profile is used.

After training, the test writes early.memory() to IndexedDB database
`bullet-belles`, version 1, store `pieces`, key `programs`, matching
artifact_page.py at eb94abb. It waits for transaction completion and
closes Chromium before copying the trained profile independently for
each restart. On the identical loopback origin, both new processes read
the saved object and must match training by deep equality. A missing
or changed record fails before playback. The restored record then enters
the same controlled boot harness as the in-memory tests. check.py
also requires both restored counts to match training for these fixtures.

This isolates profile persistence, submission order and pixels. The
fixture saves explicitly and reads before game navigation. It does not
exercise the production visibilitychange event, storage eviction, the
live page's asynchronous startup race or device-specific driver caches.

### Chromium SwiftShader restart results

Each row used its own training history. Counts across rows include
overlapping programs. All 31 sample hashes matched training on both
restarts. Early startup misses were zero for every fixture.

| Fixture | Restored per restart | Plain startup misses | Early submissions at entry | Late misses plain / early |
|---|---:|---:|---:|---:|
| Boss poses | 168 | 158 | 164 | 10 / 1 |
| Shielded films | 174 | 163 | 168 | 11 / 6 |
| Effects and rewards | 192 | 158 | 174 | 34 / 17 |

All residual misses had saved keys. Thresher missed index 167. Rise2
missed 168–173. Effects missed 174 and 176–191. Each was a first request
at or beyond the number submitted at entry. Investigate priority within
the queue before changing the storage format or adding a loading delay.

First-use sync through post-draw in ms, plain / early, single pair each:
Dreadnought 96 / 71, Thresher at one second 191 / 136, fire 429 / 244,
score 132 / 145 and coins 301 / 328. The traced early rise2 interval
was 920 ms across **three** draws versus 1,213 ms plain. Its three
animation callbacks occupied about 315, 9 and 6 ms of the marked window.
The trace does not identify a single 920 ms script stall or attribute
the remaining time to a specific cause. Only the early film restart was
traced. These diagnostics cannot predict physical phone speedups.

## Diagnostic overhead and request order

The default combat probe captures shader source references and resolves
saved-list indices only after the timed frames. No source text is
included in the JSON. To compare against inline searching, run the
effects pack twice with persistent profiles (each invocation trains
fresh profiles). Prefix only the first invocation with `POSE_LOOKUP=1`.
Save the outputs as `inline` and `deferred` and run:

```bash
python3 tools/phone-profile/combat/check.py "$out/inline"
python3 tools/phone-profile/combat/check.py "$out/deferred"
python3 tools/phone-profile/combat/lookup.py "$out/inline" "$out/deferred"
```

The control measures each list search in place and repeats the lookup
after capture to detect changed indices. The analyzer requires the same
12 frame hashes and request order across both early pages. It checks
one request per trained program in this fixture and reconciles per-frame
hit and miss counters. The `ahead` value counts raw link submissions
before a request minus previous engine misses. A failed stand-in relink
would inflate this estimate. The value does not indicate GPU completion
or identify an exact list position once the helper skips learned keys.

In the first Chromium SwiftShader pair, all 192 requests appeared in
the same order. The control spent 2.0 ms scanning at startup and 2.8,
0.4 and 4.8 ms during fire, score and coin links. The default probe
did that analysis after sampling (6.6 ms total). It still records each
event inline. Fire began with 172 vs 175 ahead submissions. The runs
therefore differ in queue progress and cannot establish a speedup.
Both missed all 11 coin links. The sequence jumps from combat to
payout, so this does not establish actual player wait time.

For a traced repeat, add POSE_TRACE as described above and run
`python3 tools/phone-profile/combat/intervals.py "$out/trace.json"`.
This intersects the marked samples with the union of animation callback
intervals on the marking thread. Time inside callbacks includes possible
waits. Time outside them can include other tasks. Neither is a measure
of GPU execution. The inline coin outlier (887 ms) did not repeat.
The traced coin sample covered 525 ms with 519 ms inside callbacks.
The traced first fire sample spent 801 ms inside a callback despite
zero misses and only 2.8 ms of measured list scans. The remaining cost
is unresolved. No changes to the game or production shader helper.

## First-use WebGL calls

For the effects build, set `POSE_CALLS=1 POSE_PERSIST=1` on the Node
runner. Run check.py and calls.py on the same output. Run
`node tools/phone-profile/combat/test-calls.cjs` to test phase accounting.
Only the effects fixture marks all three phases. Sync starts before
stage.sync and ends before queue_redraw. Arms covers the attack overlay's
draw function. Render includes all remaining time until post-draw and
fixture checks. The GL column is a subset of those phases. It sums
elapsed time in wrapped WebGL2 prototype methods, including synchronous
waits. The remaining time also includes engine work and scheduling.
These are wall times from a software renderer with timer overhead.
They cannot determine exclusive script, GPU or physical phone time.
Frame-hash readback is outside the measured interval.

For an isolated follow-up set `POSE_TYPE_TEST=1` as well. Only the early
page then answers SHADER_TYPE from the creation argument for known
shader handles. Other queries and unknown handles pass through. Check
that link counts, pixels and queue progress match before comparing
time. A drop in one query can move the wait to a later operation.

### Isolating shader-type queries

Run both variants with POSE_DELAY=16000 for this diagnostic only. Use
`python3 tools/phone-profile/combat/compare-types.py full types` on
the two outputs. Both early pages restored and submitted 192 programs,
had zero misses and matched request order. All 12 hashes matched on
all six pages. The table covers first-use samples in milliseconds on
Chromium SwiftShader. Each pair is baseline / type cache.

| Sample | Elapsed | SHADER_TYPE | LINK_STATUS | SCISSOR_TEST |
|---|---:|---:|---:|---:|
| Fire | 328.2 / 390.6 | 191.5 / 0 | 22.8 / 245.1 | 29.1 / 38.4 |
| Score | 107.0 / 143.6 | 24.7 / 0 | 8.8 / 42.7 | 35.7 / 40.4 |
| Coins | 243.9 / 209.4 | 115.3 / 0 | 11.8 / 86.5 | 50.5 / 52.5 |

At eb94abb early_shaders.js line 40 queries shader type before checking
the pool. The wrapper then checks the stand-in's link status at lines
50–53. In this pair, eliminating type queries coincided with longer
link checks on every sample. The result is consistent with waiting for
prior work at the next synchronous query. It cannot isolate the work
being waited on. Baseline fire spent 264 ms in WebGL calls versus
8.2 ms total in stage sync and 2.1 ms in overlay drawing. One pair with
variable scheduling is insufficient to rank performance on hardware.
Keep the cache experiment out of production. A useful next measurement
is program completion before first use, preserving link validation.

## Submitted versus complete

Use the effects fixture with `POSE_PERSIST=1 POSE_CALLS=1 POSE_COMPLETION=1`.
Run check.py, calls.py and completion.py on its JSON lines. Run
`node tools/phone-profile/combat/test-completion.cjs` to exercise
supported, unsupported, late-submission and blocking paths.

On the early page only, record advance links after the menu boundary.
Before each sample, query COMPLETION_STATUS_KHR once per outstanding
program if supported. A hit is paired to its snapshot by the actual
stand-in WebGLProgram object. A submission after the snapshot has
unknown status even if it becomes a hit within that sample. Completion
does not imply a successful link. Normal validation stays enabled.

For a separate blocking experiment add `POSE_PREFLIGHT=1 POSE_DELAY=16000`.
This explicitly checks LINK_STATUS once per pending program before the
first sample that sees it. The longer delay is test setup. Preflight
does not establish whether a program was ready before the check. Add
the snapshot durations to timed frames when comparing work. The
per-program wait is included in the snapshot and must not be added
again. Compare only fully submitted runs with matching samples, e.g.
the earlier calls.py baseline. No busy polling or changes to production.

Chromium SwiftShader did not expose KHR_parallel_shader_compile here.
The normal run had 20 late hits and 14 misses. One of the three score
hits arrived after its snapshot. No nonblocking readiness conclusion
is possible on this renderer.

With the diagnostic delay, all 34 late programs returned a successful
link status in the first snapshot (42.5 ms). The traced fire sample
still took 408.7 ms including 255.8 ms inside SHADER_TYPE queries.
Count 451.2 ms including that snapshot. The earlier untraced fully
submitted baseline took 328.2 ms on fire. Both had 192 submissions,
zero misses and identical request order and 12 pixel hashes. Tracing
and scheduling differ, so this pair does not quantify a regression.
It shows that a successful prior link check alone did not prevent a
long first-use interval. Do not add a blocking readiness gate based on
this result.

## Compare both shader probes with one trained profile

Build the effects fixture and set out to its printed directory. Use a
temporary filesystem large enough for five disposable browser profiles.
The optional trace prefix creates a local trace per comparison.

```bash
POSE_MATRIX=1 POSE_TRACE="$out/trace" CHROMIUM=/usr/bin/chromium \
  node tools/phone-profile/combat/run.cjs "$out/web" build/boot508/early.js >"$out/matrix"
python3 tools/phone-profile/combat/matrix.py "$out/matrix"
```

Matrix mode uses the training run followed by four new browser processes.
Each gets a separate copy of the same closed training profile. Every
comparison enables early submission, API timing and the same long
diagnostic delay. Baseline uses the original helper. Types remembers
shader types at creation. Preflight checks each advance link once.
Combined does both. All paths preserve normal link validation.

The analyzer requires matched pixels, request order, 192 advance links,
zero misses and successful preflight of all 34 effects programs where
enabled. It charges the full preflight snapshot to the sample in which
it ran. The output shows individual first-use rows and the sum across
all 12 samples. The latter excludes startup, diagnostic delay, readbacks
and time between samples. Other GL excludes the four named query types.
Outside GL is residual wall time, including measurement overhead,
scheduling and engine work. No value measures exclusive GPU time.

### First matched comparison

Chromium SwiftShader, one traced pass per configuration. All 12 hashes
and all 192 request positions matched. Durations are in milliseconds.
Fire and total include preflight. The last two columns are subsets of
the total after the preflight check.

| Configuration | Fire | Sum of 12 samples | Link status | Uniform block index |
|---|---:|---:|---:|---:|
| Baseline | 426.3 | 1176.4 | 52.7 | 20.1 |
| Types | 462.7 | 934.0 | 430.4 | 17.4 |
| Preflight | 562.6 | 1289.2 | 0.2 | 17.6 |
| Combined | 477.7 | 841.0 | 0.7 | 382.3 |

The combined pass spent 41 ms on preflight and 258.6 ms across 203
getUniformBlockIndex calls during fire. One call alone occupied
120.6 ms. The API boundary where a wait appears can change with the
query sequence. These measurements cannot attribute that time to
lookup computation alone. The lower combined sum includes a large
coin difference (439.1 to 195.9 ms) while fire got slower. Hold both
changes pending repeated, order-balanced measurements on hardware.

### Uniform block query placement

Use the same effects fixture and profile requirements as the matrix above.

```bash
POSE_PLACEMENT=1 CHROMIUM=/usr/bin/chromium \
  node tools/phone-profile/combat/run.cjs "$out/web" build/boot508/early.js >"$out/placement"
python3 tools/phone-profile/combat/matrix.py "$out/placement"
```

The four restarts run in link, block, block, link order. Both arms check
LINK_STATUS on the 34 advance programs before the first fire sample.
The block arm also queries a deliberately absent uniform block once
per successful link. This tests whether an extra early query can absorb
a later wait. All regular validation, shader type and uniform lookups
still run. The inclusive column charges the full upfront cost. A driver
may handle absent names differently from actual blocks. Treat any
timing difference as specific to this sequence and renderer.

Chromium SwiftShader, two restarts per arm, 270 × 480. All 12 hashes
and 192 program request positions matched with zero misses. The extra
queries took 35.8 and 10.4 ms. Subsequent block lookups across all
samples dropped to 1.5 and 1.2 ms from 30.4 and 17.1 ms. Inclusive
first fire took 793.6 and 649.8 ms versus 685.7 and 446.0 ms for link
alone. The 12-sample totals also rose in both pairs. With substantial
run variation and no demonstrated net win, skip this extra check.
These software results do not establish performance on phones.

### Shader type checks between draws

Use the same effects build as the matrix. This mode starts one training
browser and one restart, with normal validation and no extra GL queries.

```bash
POSE_SEQUENCE=1 CHROMIUM=/usr/bin/chromium \
  node tools/phone-profile/combat/run.cjs "$out/web" build/boot508/early.js >"$out/sequence"
python3 tools/phone-profile/combat/matrix.py "$out/sequence"
```

The call meter records selected API names and durations only. For each
SHADER_TYPE or LINK_STATUS check the analyzer counts drawArrays and drawElements calls
(including instanced variants) since the preceding check of the same kind or start
of that sample. It checks counts and sums against the normal meter and
requires all draws and measured queries to occur in the render phase. A
zero count does not exclude prior frames, uploads, clears or other GPU
work. The listing shows individual waits of at least 5 ms. The summary
includes all checks. The test detects timing associations only.

One Chromium SwiftShader restart matched the 12 training hashes and the
192 request positions of the previous placement control. Nine type
checks with intervening draws accounted for 48.4 ms versus 26.9 ms for
59 without. All three type waits above 5 ms followed draws. Link status
showed 62.2 ms for nine with intervening draws and 113.9 ms for 25
without. Draws alone cannot explain the observed link waits. No device
or production speedup is inferred from this instrumented run.

### Repeat first-use link timings by program

With the effects fixture, run one training session and three independent
restarts copied from the same closed Chromium profile.

```bash
TMPDIR=/dev/shm POSE_REPEAT=1 CHROMIUM=/usr/bin/chromium \
  node tools/phone-profile/combat/run.cjs "$out/web" build/boot508/early.js >"$out/repeat"
python3 tools/phone-profile/combat/repeat.py "$out/repeat"
```

Choose a temporary directory with space for four browser profiles.
The meter uses a WeakMap keyed by the actual stand-in WebGLProgram
to associate LINK_STATUS durations with each request. No handle or
shader source is exported. IDs are positions in this training list.
The analyzer requires exactly one observed link check per effects
program, reconciles timings against the frame's complete link sequence,
and validates hashes, request order and zero misses on every restart.
It ranks the 34 programs by median and flags those taking at least
5 ms each time. The measured wall time can include prior queued work.
The same draw order on each restart cannot isolate intrinsic shader cost.

Three Chromium SwiftShader restarts matched all 12 frame hashes and 192
request positions. No individual program's LINK_STATUS took 5 ms or
more every time. All 17 first-fire link checks together took 28.6,
45.1 and 37.8 ms. First fire took 386.8, 609.4 and 485.2 ms. The
tracked render sequence was identical. The first SHADER_TYPE check
after draw 25 took 128.0, 272.9 and 189.9 ms, after draw 27 it took
44.0, 47.8 and 54.0 ms, and after draw 29 it took 38.4, 64.3 and
58.9 ms. These three checks cover 54–63% of the sampled first frame.
Profile the draw groups ending at 25, 27 and 29 before proposing
another query cache. These measurements cannot identify GPU execution
time or establish phone performance.

### Draw groups before first-fire waits

Run the effects fixture with the same pack as the repeat test. The second
argument to draws.py is the retained repeat file (or sequence baseline).

```bash
TMPDIR=/dev/shm POSE_DRAWS=1 CHROMIUM=/usr/bin/chromium \
  node tools/phone-profile/combat/run.cjs "$out/web" build/boot508/early.js >"$out/draws"
python3 tools/phone-profile/combat/draws.py "$out/draws" "$out/repeat"
node tools/phone-profile/combat/test-draws.cjs
```

The probe watches program links, program use, viewport and draw framebuffer
bindings from startup. It adds no WebGL queries. It logs only draw arguments,
state and local ordinals during the measured samples. The analyzer resolves
the ordinals against the saved training list and checks all 12 pixel hashes,
192 request positions and tracked render sequences against the first control
restart. Output includes both fire samples. Draw numbers start at one for
each sample. Target zero means the default framebuffer. Other targets are
local binding IDs. Viewports are x, y, width, height. Count is the number
of indices or vertices per instance, not the number of visible pixels.

One SwiftShader restart matched both previous controls. All three
slow groups used target 8 and the 270 × 480 viewport. Each contained
exactly one distinct program requested during the sample.

| Draw group | Newly requested program | Draws using it | Count × instances | Following type check |
| --- | --- | --- | --- | --- |
| 1–19 | none | — | — | 0.6 ms |
| 20–25 | 162 | 20 | 6 × 3 | 171.5 ms |
| 26–27 | 167 | 26, 27 | 6 × 17 and 6 × 2 | 58.7 ms |
| 28–29 | 172 | 28 | 2496 × 1 | 67.8 ms |

The largest instance batch in these groups (draw 24, 72 × 160)
used program 151 requested before the sample. These timings measure
waits at the next query, not individual draw costs. Test first use
of 162, 167 and 172 separately before attributing a stall to a batch.
