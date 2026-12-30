# First gameplay interval

Use the disposable Web stage described in README.md and the b0ee8be
shader noted in MEMORY.md. Keep the unmodified game export separate.
The profiler restores staged source files and leaves a diagnostic build.
The opening route uses the same pilot and Easy selection as STALLED_FRAMES.md.

```bash
set -eu
t=tools/control-cost
export CHROMIUM=/usr/bin/chromium TRACE_RUN=1 CPU_RATE=4 LOCAL_ONLY=1
export PHASE_RUN=1 OPENING_ONLY=1 GL_TIMING=1 AUDIO_PROBE=observe
unset MEMORY_RUN
bash "$t/export.sh" "$d"
for mode in stock register stream; do
  AUDIO_TRIAL="$mode" node "$t/run.cjs" "$d/build/web" >"build/trial-$mode.jsonl" 2>"build/trial-$mode.log"
done
python3 "$t/opening.py" build/trial-{stock,register,stream}
for mode in stream stock; do
  CHECK_AUDIO=1 AUDIO_TRIAL="$mode" node "$t/run.cjs" "$d/build/web" >"build/buffer-$mode.jsonl" 2>"build/buffer-$mode.log"
done
python3 "$t/opening.py" build/buffer-{stream,stock}
```

The first active interval spans post-draw 0 to post-draw 1, eight
physics ticks. Listener time includes music startup and lies inside
physics time. Residual subtracts battle tick, scene sync and audio
listener from the pre-render interval. WebGL totals count calls taking
at least 1 ms. They overlap frame timings and may include waits for
previous commands. The first GL record includes all startup activity.
Do not add nested times or compare frame zero with later frames.

## Results

Chromium SwiftShader with 4× CPU throttling, desktop, 270×480.
The first suspended-audio probe spent 2,960 ms inside sound.listen
over a 4,620 ms interval. The following runs used active Web Audio
and separate fresh browsers. Times in ms, one trial per condition.

| Battle track | Coin preparation | First play call | Listener | Other residual | Draw | Between | First interval |
|---|---:|---:|---:|---:|---:|---:|---:|
| Stock | 0 | 3160 | 3165 | 104 | 972 | 712 | 4996 |
| Register sample at coin | 2341 | 701 | 706 | 48 | 941 | 842 | 2564 |
| Stream | 1 | 4 | 9 | 108 | 1462 | 824 | 2446 |

The stock play call accounts for almost the entire earlier unexplained
interval. Pre-registration performs one synchronous operation and moves
a large stall to the cabinet. Even streaming leaves a substantial draw
cost. Shader status queries alone consumed 619–638 ms in this interval
across the three trials. The opening report checks the first eight
frames for matching wave, time, boss, enemy, recruit, tick and event
fields. It does not validate full replay or audio parity.

## Audio safety check

CHECK_AUDIO adds counters to the served worklet only. It reads the same
buffer occupancy test as the output callback and emits cumulative counts
every 256 requests. The report differences consecutive complete groups
after the battle play call using audio clock timestamps. No audio is
captured. Under throttling the worklet lacked a complete block for
1245/1280 requests in the streaming trial and 1254/1280 in the stock
trial. This measures the worklet path only. Browser-native samples
can play independently of that path. The counts do not measure audible
gaps in the stock track. Switching to streamed audio would depend on
this starved path. Keep stock playback.

Next investigate asynchronous preparation of browser-native samples
with correct loop points, pitch, ducking and pause behavior. Registering
one whole sample at coin insertion is too costly. Verify real-device
audio and frame pacing before any engine change. No production patch
is included.
