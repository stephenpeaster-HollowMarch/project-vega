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
