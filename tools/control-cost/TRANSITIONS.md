# Wave transition costs

Use the disposable stage in OPENING.md (b0ee8be game assets). Compare
the stock bridge against the candidate on otherwise identical exports.
Copy the respective tools/bridge3d/bridge.gd to the disposable stage
before each export. Use the same profiler on both. Never deploy this build.

```bash
set -eu
t=tools/control-cost
export CHROMIUM=/usr/bin/chromium TRACE_RUN=1 PHASE_RUN=1 GL_TIMING=1
export AUDIO_TRIAL=stock CPU_RATE=4 LOCAL_ONLY=1 AUDIO_PROBE=suspend
unset OPENING_ONLY CHECK_AUDIO MEMORY_RUN
for variant in stock cache; do
  if [[ "$variant" == stock ]]; then
    git show b0ee8be:tools/bridge3d/bridge.gd >"$d/stage/bridge.gd"
  else
    cp tools/bridge3d/bridge.gd "$d/stage/"
  fi
  bash "$t/export.sh" "$d"
  node "$t/run.cjs" "$d/build/web" >"build/transition-$variant.jsonl" 2>"build/transition-$variant.log"
done
python3 "$t/transitions.py" build/transition-{stock,cache}
```

One successful full Easy campaign per variant, Vega, Chromium SwiftShader
at 270×480 with 4× CPU throttling. One aborted candidate launch timed out
at coin insertion before playing and was excluded. As in STALLED_FRAMES.md,
audio was suspended and external ending videos were absent. The pose
sheet is requested at knockout before the shop and before any boss film
can start. Scheduling that first synchronous load during those later
events risks missing its first use. Instead retain a single reference
through wave two so the next request reuses the same imported texture.

| Entering wave | Stock / cache interval ms | Sheet ms | Worst within ±4 simulation seconds ms |
|---|---:|---:|---:|
| 2 | 1128 / 1127.5 | 661.3 / 660.5 | 1524.8 / 1363.5 |
| 3 | 1210.1 / 420.5 | 805.7 / below resolution | 1488.6 / 2278.6 |

The second reload disappeared. Wave two texture peak rose from 353.76
to 362.13 MiB. Both campaigns peaked at 375.30 MiB in wave three.
The first load remains. The slower adjacent frame at 185.717 s spent
1754.7 ms inside audio. Do not infer better overall pacing. Test active
audio and phone memory before integration. Retain the existing audio
path given the worklet results in OPENING.md.

Both victories reached 283.383 simulation seconds with 278 recruits.
Transition times and counts matched. Browser scheduling produced 2151
and 2152 frames. At 875 common active ticks wave, boss flag, enemy and
recruit counts, pickup and special flags matched. Only five ticks
overlapped in wave three. This is sampled evidence, not replay or pixel
parity. No Nyx or physical phone run was made.

## Ten longest intervals per run

Ranks are independent. Times are simulation seconds and durations are ms.

| Rank | Stock time | Stock duration | Cache time | Cache duration |
|---|---:|---:|---:|---:|
|1|70.100|5454.0|70.100|5195.4|
|2|0.133|4993.2|0.133|4909.8|
|3|238.033|2017.3|185.717|2278.6|
|4|260.267|1880.1|260.217|2141.0|
|5|174.600|1604.0|238.117|1925.5|
|6|107.367|1524.8|46.133|1732.0|
|7|185.633|1488.6|265.817|1480.3|
|8|46.133|1394.9|174.550|1454.0|
|9|60.633|1234.3|107.367|1363.5|
|10|30.800|1232.2|41.467|1280.8|
