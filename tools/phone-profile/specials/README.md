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
