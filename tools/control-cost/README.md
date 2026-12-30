# Cold page to control

Use revision 892c51f, Godot 4.7.2 Web templates, Bash, Python 3, Node,
Playwright and Chromium. The export is diagnostic only. It puts timing
markers in disposable game scripts, restores their sources on exit and
leaves an instrumented Web build. Never deploy this build.

```bash
set -eu
mkdir -p build
d=$(bash tools/bridge3d/prepare.sh)
godot --headless --path "$d" --import
bash tools/bridge3d/compress.sh "$d"
godot --headless --path "$d" --import
t=tools/control-cost
bash "$t/export.sh" "$d"
python3 "$t/pack.py" "$d/build/web/index.pck"
export CHROMIUM=/usr/bin/chromium CPU_RATE=1
for i in 1 2; do
  node "$t/run.cjs" "$d/build/web" >"build/control$i.json"
done
python3 "$t/report.py" build/control{1,2}.json
```

Fresh Chromium processes with SwiftShader at 270×480, normal CPU speed,
40 Mbps downstream and 40 ms simulated latency over loopback. The runner
presses Enter when the cabinet accepts coins, again to advance insertion,
and again at selection. It holds Right after the first post-draw with
playing set, ending on post-draw with Right recognized and x above 270.
The result includes menu gates, browser input dispatch, test driver delay
and drawing. Post-draw is not physical display presentation. This is a
repeatable fast keyboard path, not phone timing or a human playthrough.

The browser records encoded body sizes excluding headers, plus decoded
sizes and overlapping request times. The package inventory gives internal
file sizes before transport gzip. It cannot assign precise transfer time
to individual files inside the single PCK.

The local page includes the game's notes, film and screen interfaces.
This uses one PCK and one WASM response. A hosted split-file loader,
real network, mobile GPU, or warm cache can give very different results.
A separate CPU_RATE=4 trial reached coin-in but timed out waiting for
pick-ready after 150 s. Do not count that as a successful launch or
attribute it to any specific cause. The first normal-speed launch
overlapped that test and was excluded from the comparison.

## Size priorities

| PCK group | Bytes before HTTP compression |
|---|---:|
| Imported textures | 77,654,504 |
| Video | 22,584,443 |
| Vorbis audio | 6,816,663 |
| Scenes | 6,409,380 |
| Compiled scripts | 612,716 |
| Other files and overhead | 339,062 |

The pickup turn atlas is the largest single file at 11,910,903 bytes.
The two hip sheets total 10,549,892 bytes. Profile on-demand delivery of
later encounters and unselected characters first. Verify first use, swaps
and offline behavior before moving anything. Lazy loading from within
the same package cannot shorten its initial transfer.

## Timing key

Each interval starts at the preceding chronological marker. The download
barrier ends when both WASM and PCK responses finish. Ready means entry
into main._ready. Bridge-loaded includes loading and constructing the
battlefield. Bridge-enter through bridge-ready break down its tree setup.
Menu-open to first-draw includes initial rendering. Coin-ready is the
first post-draw after the cabinet age gate. Coin-in through pressed
include scripted keyboard round trips and selection. Deploy starts the
run. Playing is the first game post-draw. Steer records the recognized
arrow key, then moved confirms the position change after drawing.

## Cold results

First game post-draw at 42.20 / 41.26 s, movement confirmed at
45.27 / 44.30 s. The roughly three seconds from playing to steer
includes the driver waiting for the browser. It is not a measurement
of input latency alone.

| Request | Mean duration ms | Encoded bytes | Decoded bytes |
|---|---:|---:|---:|
| /index.pck | 26595 | 113415672 | 114416768 |
| /index.wasm | 4426 | 10142412 | 39514754 |
| /index.js | 88 | 68659 | 279815 |
| /index.html | 54 | 29884 | 29884 |
| /index.png | 65 | 21443 | 21443 |
| /index.icon.png | 47 | 5700 | 5700 |

| Ranked interval ending at | Run 1 ms | Run 2 ms |
|---|---:|---:|
| download barrier | 27214.4 | 26365.3 |
| first-draw | 5029.5 | 5042.8 |
| steer | 3012.6 | 2988.6 |
| ready | 2574.7 | 2980.4 |
| coin-ready | 2590.6 | 2160.8 |
| bridge-loaded | 1525.3 | 1561.3 |
| pick-ready | 712.5 | 651.5 |
| playing | 620.9 | 625.2 |
| pressed | 633.0 | 580.1 |
| deploy | 390.5 | 392.5 |
| coin-in | 314.6 | 350.2 |
| boss | 253.4 | 228.7 |
| supplies | 65.9 | 87.5 |
| heroes | 75.8 | 74.1 |
| fort | 69.7 | 55.3 |
| sound-built | 68.9 | 51.9 |
| moved | 61.2 | 54.2 |
| boss-rigs | 29.7 | 28.9 |
| yard | 21.1 | 15.2 |
| bridge-ready | 2.9 | 2.8 |
| arcade-built | 2.2 | 2.0 |
| menu-open | 0.8 | 2.5 |
| bridge-enter | 1.5 | 0.5 |
| menu-built | 1.1 | 0.9 |
