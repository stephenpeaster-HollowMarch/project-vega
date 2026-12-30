# Paired campaign check

Use the unchanged stock and retained builds and the generated runner from
BOUNDARY.md. Use a new log directory for each suite. Run one browser at
a time. The script skips finished runs if interrupted.

```bash
bash tools/music-ready/pairs.sh "$out" build/pairs
python3 tools/music-ready/pairs.py build/pairs/{1,2,3}
python3 tools/music-ready/pack_audit.py "$out/retained"
```

Each pair is two fresh browser processes with the same Easy Vega pilot.
Order is retained first, stock first, retained first. The profiler
requires matching transitions, recruit counts, victory tick and audio
sources. It aligns each setup step with a drawn frame using the time
since the previous draw. Construction timing includes the Queen and
Hive together. Draw time is CPU time inside the render callbacks for
that frame, not GPU completion or a measurement of the Queen's first
visible pose. The new boss is hidden during the knockout.

Combat samples require at least one simulation tick, no active hit stop
at frame end and a live crowd or boss. Opening means before game second
30, later means waves two and three. Between is time outside the measured
script and draw callbacks. Other script includes work outside tick and
battlefield sync. Percentiles are computed separately and cannot be
added. PSS is sampled across the Chromium process group at 500 ms
intervals. All values are desktop SwiftShader measurements.

## Initial pack audit

A read-only repack of the retained build found a wave-three-only group.
The original opening PCK is 94,986,706 gzip bytes. Rebuilding with the
same compression and removing only the two imported train models and
their two textures leaves 91,773,928 bytes. Moving the train warning
sample too leaves 91,733,901 bytes, saving 3,252,805. Repacking all five
into the final pack adds 3,250,993 bytes to that download. These are
byte estimates on existing compiled assets, before any script changes.

The train condition in src/hazards.gd is wave == 2 (zero-based).
src/battle.gd passes stage to begin. src/sound.gd requests h_train
only for the train, via a lazy sample lookup. The barrier script
preloads both scenes even when the train never appears. Change those
two dependencies to deferred loads after mounting the last pack and
before rolling_stock. Keep import remaps, the barrier, laser and shared
shader dependencies up front. Test direct stage starts and the actual
train encounter before enabling. No assets have been removed.

Keep the turns atlas, both commanders' action sheets, sword movies
and early loss/continue clips in the initial export. The allies cheer
sheet is bound on startup and needed at the first celebration. Moving
it would add work at the very transition under investigation.

## Three pairs

Each cell shows stock / retained. All six victories matched on tick
17003 with 278 recruits, with earlier transitions at ticks 6348 and
11129 and 256 and 268 recruits. Music source sequences matched.
One additional retained attempt in pair two timed out waiting for the
selection menu after coin input. It never entered play. The failed log
was preserved separately and the attempt repeated.

| Metric | Pair 1 | Pair 2 | Pair 3 | Median paired change |
| --- | ---: | ---: | ---: | ---: |
| Browser peak MiB | 2438 / 2335 | 2485 / 2419 | 2375 / 2371 | −66 |
| All p95 ms | 307 / 346 | 385 / 427 | 487 / 401 | +40 |
| Combat p95 ms | 314 / 351 | 387 / 452 | 523 / 406 | +37 |
| Opening combat p95 ms | 288 / 345 | 194 / 315 | 374 / 388 | +57 |
| Wave 2 entry ms | 413 / 241 | 350 / 309 | 435 / 251 | −172 |
| Wave 2 worst held ms | 413 / 418 | 350 / 453 | 435 / 457 | +21 |
| Wave 2 through resume ms | 1134 / 1528 | 1050 / 1418 | 1642 / 1643 | +368 |
| Wave 3 entry ms | 328 / 352 | 519 / 363 | 351 / 276 | −75 |
| Wave 3 worst held ms | 328 / 421 | 519 / 541 | 351 / 713 | +93 |
| Wave 3 through resume ms | 916 / 1185 | 1381 / 1732 | 1103 / 1508 | +351 |

Keep stock. Entry improved in five of six comparisons but the worst
held frame and time through resume increased in all six. Queen/Hive
construction took 149/163/178 ms of the measured 160/176/190 ms
script cost on its frame. Drawing took 4.6/6.6/3.0 ms. The later
boss construction took 223/268/355 ms. Move invariant mesh conversion
to the build step and verify matching vertex data before another trial.

The retained build downloads and inflates the second pack during the
opening and performs 163 incremental boss audio mixes via a temporary
in-memory file. Fetch plus inflation completed 32–38 seconds after the
playing marker. Audio preparation finished by 42 seconds with per-slice
p95 of 7–10 ms. Both overlap early combat. It also prepares the selected
ability on first charge and keeps checking registration after completion.
The final pack finished before the wave-two battle track request in
every pair. Neither transfer explains the entire later-wave variability.

The largest variable component was outside the measured callbacks.
Across the slowest 5% of combat frames, average script time decreased
in all three pairs while draw callback time rose by 7–22 ms. The mean
between-callback interval changed by +36, +135 and −178 ms. The
simulation tick p95 changed by at most 0.5 ms. There is no evidence
here for reducing enemy counts. These traces cannot assign browser
scheduling gaps to a particular subsystem. Isolate download pacing
from incremental audio next with matched opening-only tests. Repeat
on hardware before projecting an FPS or memory benefit.
