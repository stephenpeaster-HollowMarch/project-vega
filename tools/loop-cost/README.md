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
