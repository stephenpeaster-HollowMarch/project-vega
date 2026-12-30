# Distributing wave setup across the knockout pause

Follow COMBINED.md first, retaining both Web directories and the
generated runner. Run sequentially with the same browser and settings.
The first pair runs combined then stock. The second uses the exact
same exports in reverse order. The next two trials change the
temporary gate scheduling and adds per-step timing.

```bash
set -eu
export CHROMIUM=/usr/bin/chromium CPU_RATE=1
unset LOCAL_ONLY
mkdir build/reverse
for mode in stock combined; do
  node build/profile.cjs "$out/$mode" "$mode" >build/reverse/$mode.jsonl 2>build/reverse/$mode.log
done
bash tools/music-ready/boundary.sh "$d" "$out"
node build/profile.cjs "$out/staggered" combined >build/reverse/staggered.jsonl 2>build/reverse/staggered.log
bash tools/music-ready/boundary.sh "$d" "$out" retain
node build/profile.cjs "$out/retained" combined >build/reverse/retained.jsonl 2>build/reverse/retained.log
python3 tools/music-ready/boundary_report.py build/combo build/reverse
```

The earlier diagnostic readied all assets on the first stage-change
tick. The new probe uses the existing 26-tick knockout hold. It copies
and mounts the next pack on entry, constructs the next boss after one
draw, and prepares the celebration sheet after another. The trace's
post-draw timestamp prevents physics catch-up from running multiple
steps on the same frame. A missing pack still holds the simulation.
The report checks the remaining hold count at each step, including the
last one, and compares the stage entry ticks, recruit counts, victory
tick and audio source properties. This is a disposable pilot test.
Direct wave starts, retries and interrupted delivery need separate
coverage before considering integration.

Frames are post-draw intervals. Worst held frame includes the entry.
Through resume measures the time from the last pre-transition frame
to the first frame with advancing game time after the hold. Script
measures the maximum pre-render work during the hold. Times in ms.

| Build in run order | Wave 2 entry / worst / script / through resume | Wave 3 entry / worst / script / through resume | Overall p95 | Peak PSS MiB |
| --- | --- | --- | ---: | ---: |
| Combined | 699 / 699 / 511 / 1581 | 598 / 598 / 411 / 1193 | 324.7 | 2416 |
| Stock | 360 / 360 / 226 / 1101 | 353 / 353 / 191 / 962 | 283.7 | 2562 |
| Stock repeat | 350 / 350 / 203 / 1265 | 483 / 483 / 230 / 1273 | 297.5 | 2533 |
| Combined repeat | 668 / 668 / 492 / 1642 | 410 / 410 / 239 / 953 | 349.5 | 2557 |
| Staggered | 214 / 424 / 179 / 1294 | 265 / 495 / 291 / 1389 | 296.3 | 2398 |
| Staggered with sheet retained | 226 / 514 / 202 / 1352 | 204 / 366 / 202 / 918 | 280.5 | 2430 |

The bridge normally drops the cached sheet on its first draw after the
stage changes. Delaying get_ready by two draws lost that reuse. Sheet
setup alone took 187.9 ms on wave 3. Keeping a reference through the
third step restored the fast path at 0.1 ms. Both gates finished with
12 hold ticks left. Across all six runs the wave transitions occurred
at ticks 6348 and 11129 with 256 and 268 recruits. Victory came at tick
17003 with 278 recruits. The audio source sequences matched.

The single-frame combined variant had worse p95 than stock in both
orders. Its initial memory saving did not repeat. Near game time
179–181 seconds the 1045 ms combined gap (971 ms between frames) fell
to 470 ms on repeat (137 ms between frames, 286 ms drawing). No stable
one-second stall was established in that window.

Retest the retained variant before rollout. Its first entry frames
improved but the worst held wave 2 frame remained above both stock
trials. One software-rendered run cannot establish a device FPS or
memory improvement. Next isolate Queen construction and first draw.
