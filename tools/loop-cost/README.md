# Web sample restart cost

Use a disposable bridge stage only. The probe replaces the exported main scene,
uses the game's Sound player, and stops after three tracks. Never ship this build.
Requires Godot with Web templates, Node with Playwright and Chromium, and Python 3.

```sh
mkdir -p build
d=$(bash tools/bridge3d/prepare.sh)
godot --headless --path "$d" --import
bash tools/loop-cost/stage.sh "$d"
for mode in stock zero offset; do
  MODE=$mode CPU_RATE=4 CHROMIUM=/usr/bin/chromium node tools/loop-cost/run.cjs "$d/build/web" >"build/$mode.log" || exit 1
done
python3 tools/loop-cost/report.py build/{stock,zero,offset}.log
```

Only the first browser source per track is advanced to its last 1.25 seconds.
Godot still requests playback from zero. Stock leaves restart behavior alone.
Zero and offset enable native Web Audio looping in the isolated page at zero
and the game's configured loop point respectively. The native offset column
is the requested browser setting, not a measurement of speaker output.

Frame intervals come from Godot process frames. The baseline covers 1000 to
250 ms before the estimated end on the audio clock. The boundary maximum
includes the interval crossing +250 ms. Restart delay measures when the second
source is started relative to the predicted end. Muted tests cannot establish
audible continuity. Raw edge and zeroEdge are absolute decoded sample steps
per channel at the configured and zero wrap points, before mixing.

## Initial observations

Godot 4.7.2 release Web, muted Chromium with SwiftShader and 4x CPU
throttling, fixed menu / battle / boss order. Maximum frame gap in ms.

| Mode | Menu | Battle | Boss |
| --- | ---: | ---: | ---: |
| Stock first | 1398 | 169 | 217 |
| Native configured offset | 20 | 188 | 61 |
| Native zero | 32 | 26 | 23 |
| Stock repeat | 983 | 186 | 183 |

Both stock runs issued a second start at zero, 169–1380 ms late. The first
track may include cold costs. An unthrottled registration trace showed forward
loop begins of 19, 58 and 68 with end 0, losing fractional seconds. Maximum
channel steps at zero versus configured were 0.214 vs 0.041, 0.012 vs 0.018
and 0.353 vs 0.063. Switching to configured offsets would change playback.

Native zero merits testing through the full track with pause, pitch, stop,
fade and replay on devices before integration. One native trial per variant
cannot establish a device speedup. No runtime patch is installed.

The 102 unique OGG files under assets/audio total 6,201,403 bytes. Summing
individual Python gzip level 9 lengths yields 6,074,812 bytes (2% smaller).
This is a source audit, not incremental savings on a compressed pack.

## Optional buffer sharing for long samples

`reuse.py` creates a separate candidate loader from the exact reviewed
Godot 4.7.2 single-thread release loader. It refuses unknown input and
existing output files. Keep the original loader and test the copy locally.
No build or deployment step applies this automatically.

In this loader, both callers assign the buffer to a fresh Web Audio source
node. They do not modify its PCM. Every start normally copies each channel
to a temporary array and then into another AudioBuffer. Sharing the original
decoded buffer for samples of at least ten seconds removes both copies.
The battle track at 44.1 kHz has 5,065,106 stereo frames, so these explicit
copies total 81,041,696 bytes per start. Browser-internal copies, retained
memory and peak process memory are separate. Each source still owns its
own timing, gain path and pitch controls. The existing Web restart at zero
is preserved. Do not combine this comparison with the native-loop trials.

After running stage.sh above, from the repository root:

```bash
set -eu
out=$(mktemp -d "$PWD/build/buffer.XXXXXX")
web="$d/build/web"
python3 tools/loop-cost/reuse.py "$web/index.js" "$out/reuse.js"
export CPU_RATE=1 CHROMIUM=/usr/bin/chromium MODE=stock
unset CHECK_PCM TEST_LOADER
for k in stock1 reuse1 reuse2 stock2; do
  unset TEST_LOADER
  if [[ $k == reuse* ]]; then export TEST_LOADER="$out/reuse.js"; fi
  node tools/loop-cost/run.cjs "$web" >"$out/$k.log"
done
python3 tools/loop-cost/compare.py "$out"/{stock1,reuse1,reuse2,stock2}.log
python3 tools/loop-cost/report.py "$out"/{stock1,reuse1,reuse2,stock2}.log
export CHECK_PCM=1
node tools/loop-cost/run.cjs "$web" >"$out/verify-stock.log"
TEST_LOADER="$out/reuse.js" node tools/loop-cost/run.cjs "$web" >"$out/verify-reuse.log"
grep '^CPU PCM ' "$out/verify-stock.log" >"$out/stock.txt"
grep '^CPU PCM ' "$out/verify-reuse.log" >"$out/reuse.txt"
cmp "$out/stock.txt" "$out/reuse.txt"
```

The check runs separately because copying and hashing every channel
distorts the timing. It checks the input to the Web Audio graph before
mixing. Initial timing runs from the probe request through entry to the
first source start, including registration. Restart timing uses the audio
clock at entry to the second start relative to the predicted end.

Four muted unthrottled Chromium launches, stock / reuse / reuse / stock:

| Track | First start ms, stock → reuse | Restart delay ms, stock → reuse |
|---|---|---|
| Menu | 715 → 591, 700 → 499 | 79 → 1, 201 → 10 |
| Battle | 491 → 293, 464 → 457 | 30 → 10, 18 → 10 |
| Boss | 509 → 438, 315 → 419 | 30 → 10, 39 → 1 |

All twelve channel digests matched in two separate verification launches.
Five of six maximum boundary frame gaps improved. One menu gap rose from
83 to 87 ms. Keep this optional pending full-game pause, pitch, overlapping
playback and device tests. This isolated probe cannot measure overall time
from deployment to the first playable frame.
