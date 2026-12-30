# Full-game Web audio route

This is an opt-in diagnostic for the Godot 4.7.2 single-thread Web export.
It leaves the production loader and build process unchanged. Use only a
disposable compressed stage. The diagnostic overwrites that stage's Web
export and restores its source entry point. Never deploy the test export.

From the repository root with Godot Web templates, Python 3, Node with
Playwright, Chromium and GNU tools installed, run

```bash
set -eu
mkdir -p build
d=$(bash tools/bridge3d/prepare.sh)
godot --headless --path "$d" --import
bash tools/bridge3d/compress.sh "$d"
godot --headless --path "$d" --import
bash tools/audio-route/stage.sh "$d"
web="$d/build/web"
python3 tools/audio-route/direct.py "$web/index.js" "$d/direct.js"
export CHROMIUM=/usr/bin/chromium CPU_RATE=1
bash tools/audio-route/run.sh "$web" "$d/direct.js"
REVERSE=1 bash tools/audio-route/run.sh "$web" "$d/direct.js"
```

Direct is the uninstrumented candidate from 378eafb. It avoids temporary
arrays when registering audio and reuses the decoded AudioBuffer on fresh
sources for samples at least ten seconds long. Each node still controls its
own gain, pitch and start time. Input and output hashes pin the exact
reviewed loader. An unknown loader or existing output file is an error.
The browser runner serves this candidate in place of index.js only on
loopback. Leave TEST_LOADER unset for stock.

## Scope

The diagnostic subclasses main, uses the real 3D bridge and taps the
cabinet coin and deploy button. Physics is stepped explicitly. After the
first tick it waits for the cabinet to uncover the game. A pause checks
the simulation clock. Fixed audio steps then test freeze, thaw, the boss
countdown crossfade, stop and battle restart. Browser output is muted.
Film, vibration and fullscreen use inert interfaces. The runner records
source starts and playback rates without extracting samples.

The report requires equal player states, clip lengths and start counts.
It checks pitch at the Web Audio node as well as in Godot, fade levels
in Godot, and buffer reuse on restart. The earlier separate PCM checks in
378eafb cover input samples. This test cannot establish audible timing,
speaker output, device compatibility or uninterrupted real-time play.

Times begin at the scripted input or call and end at entry to Web Audio
start, the Godot post-draw signal, or the first post-draw without the
cabinet. They include scheduling and game logic. They do not measure
display scanout. Deployment begins after the button animation.

## Results on the compressed 7fefb70 stage with 8b829c7

Eight fresh unthrottled Chromium SwiftShader launches at 270×480.
Order was stock/direct/direct/stock, then the reverse. All eight passed
the state checks, including a battle playback rate of 0.34 during freeze
and 1.0 after thaw. Each restart created a new source. Only Direct reused
its battle buffer. All source lengths matched across launches.

| Interval | Stock median ms | Direct median ms | Direct faster in adjacent pairs |
|---|---:|---:|---:|
| Coin to uncovered game | 6405.4 | 5880.0 | 3/4 |
| Button to uncovered game | 4802.4 | 4510.3 | 2/4 |
| Deploy to battle source | 752.9 | 490.3 | 3/4 |
| Deploy to first post-draw | 1389.7 | 1490.1 | 2/4 |
| Boss countdown to boss source | 499.3 | 310.8 | 4/4 |
| Silence to battle restart | 67.3 | 2.9 | 4/4 |

Keep Direct optional. Boss and restart results were consistent but the
first draw was mixed. Stock first draw ranged from 1071 to 3692 ms.
Retest on hardware and the latest game revision before shipping. The
newer 307c030 branch has different audio levels and assets.
