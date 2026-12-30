# Sliced boss audio experiment

This is a disposable browser benchmark. Shipping game files are unchanged
from the music-ready parent. Use a fresh stage per README.md, then run
`bash tools/music-ready/bench.sh "$d" build/comparison` with a new output
directory on Linux. The paced loader requires the staged probe scripts.
Never distribute it separately or publish the benchmark.

Only battle is explicitly prepared before menu input. The cabinet track
starts normally. The first positive ability charge registers the selected
hero's track. Switching heroes releases the unused ability sample when
stopped. There are no wave-exclusive tracks in this build. All waves
reuse battle, boss and the hero's ability. Evicting these on each victory
would force fresh registration on the following wave. The cabinet track
is reused after a run.

The pinned single-thread loader uses the Web driver's sample ID and Ogg
loop properties. One playback instance mixes at most 32,768 stereo frames
per rendered battle update. A temporary in-memory file transfers each
slice into the browser buffer and is removed on read. Registration only
happens once all frames arrive. If the boss is needed early, the normal
play call can still register the sample. No music is started by the mixer.
The check route explicitly alternates both abilities and waits for the
sliced sample before requesting it. The timing route uses the actual
pilot and has no readiness wait.

## Measurement limits

Chromium SwiftShader 270×480, CPU rate 1, local gzip, active Web Audio.
PSS sums this browser's processes every 500 ms and can miss short peaks.
Pre-battle samples stop at the first completed battle play call, which
includes registration on stock. Frame gaps include software rendering
and logging. Source latency stops at browser source start. Neither metric
measures phone performance. The pilot resets two simulated seconds after
the boss music request and ends after the next battle starts.

## Observed results

One timed launch each in paced, ready, stock order. All three reached
the retry with 280 recruits. The paced correctness run matched all 20
stereo channel digests and source properties against the two prior
control recordings. No digest work ran during timing.

| Measurement | Stock | Ready | Paced |
| --- | ---: | ---: | ---: |
| Sample count | 258 | 252 | 291 |
| Through first battle call peak PSS MiB | 1656.7 | 1584.0 | 1530.0 |
| Overall peak PSS MiB | 2208.7 | 1941.1 | 1914.4 |
| Sound setup ms | 64.0 | 1293.3 | 519.6 |
| Navigation to coin ready ms | 14156.7 | 14473.3 | 16602.6 |
| First battle play / source ms | 767.4 / 1923.9 | 3.0 / 810.5 | 2.5 / 1060.5 |
| Overdrive play / source ms | 151.0 / 324.2 | 1.2 / 141.8 | 1.1 / 151.1 |
| Boss play / source ms | 1190.6 / 1239.5 | 0.9 / 38.0 | 1.1 / 40.0 |
| Retry play / source ms | 257.1 / 276.0 | 1.0 / 15.3 | 5.3 / 27.1 |
| Post-draw gap p95 / max ms | 340.6 / 2530.5 | 318.5 / 1491.5 | 413.7 / 1868.3 |

The 163 boss slices cost 4.7 ms at median, 12.1 ms at p95 and 21.5 ms
at maximum. The lower sampled peak and faster boss start warrant more
testing. Coin readiness and p95 gaps worsened in this run. Keep stock
until repeated comparisons isolate scheduling and rendering variation.
