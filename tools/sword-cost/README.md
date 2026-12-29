# Boss film performance probe

Only run in a disposable 3D stage. This replaces its exported Web page.
Use Godot 4.7.2 and Linux Chromium with Playwright.

```bash
set -eo pipefail
d=$(bash tools/bridge3d/prepare.sh)
godot --headless --path "$d" --import
bash tools/bridge3d/compress.sh "$d"
godot --headless --path "$d" --import
cp tools/sword-cost/release.gd "$d/tests/"
godot --headless --path "$d" -s tests/release.gd
bash tools/sword-cost/stage.sh "$d"
CPU_RATE=4 CHROMIUM=/usr/bin/chromium node tools/sword-cost/run.cjs "$d/build/web" | tee "$d/movie.log"
python3 tools/sword-cost/report.py "$d/movie.log"
```

The headless check loads all five players twice, displays the rise clip,
checks both texture bindings, drops twice and tests weak references after
queued frees. The browser probe renders the bridge with 120 recruits.
It delays enabling second wind to obtain a warmed first-round control,
then exercises normal one-player-per-sync preparation. It samples scripted
combat poses at 50 ms of battle time per draw, forcing each attack warning
to cover all five clips. These are short samples, not a full live fight.
Each data row contains scene sync durations and post-draw intervals in ms.
The intervals include rendering, scheduling and video playback. Renderer
RSS is sampled asynchronously and includes unrelated engine allocations.

## Results against c1fef22

Chromium SwiftShader at 360×640 DPR 1 and 4× CPU throttling, one run each.
The cleanup runs only after combat. Timing differences before drop are noise.
These numbers cannot predict physical phone performance.

| Metric | Before | After |
|---|---:|---:|
| Godot texture bytes above baseline after preload |23,797,328|23,797,328|
| Extra texture bytes 12 draws after drop |2,451,456|0|
| Last video texture weak reference still valid |yes|no|
| Sync ms for rise, wait, chop, sweep, charge preloads |178,80,76,82,92|177,54,107,88,84|
| First rise draw interval ms |1026|928|

The residual 2,451,456 bytes equal a 672×912 RGBA charge frame. Both shader
samplers referenced it after the players left. Clearing them on drop returned
texture usage to the original 99,609,508 bytes. The early RSS increase was
about 6 MiB in both launches and later RSS fell well below the starting value.
This is a texture lifetime result, not a measured reduction in process RSS.
The initial rise hitch remains a separate investigation.

## First rise versus repeat

After exporting the same probe as above, run each profile in a fresh browser:

```bash
set -eo pipefail
for rate in 4 1; do
  RISE=1 CPU_RATE=$rate CHROMIUM=/usr/bin/chromium \
    node tools/sword-cost/run.cjs "$d/build/web" >"$d/rise$rate.log"
  python3 tools/sword-cost/rise.py "$d/rise$rate.log"
done
```

The optional mode starts a new battle and formation twice on the same bridge.
Both passes load all five players over 14 gun-phase draws, then enter the
rise at the same battle time. Between passes the probe drops the players
and waits eight draws. The WebGL context, scene and compiled programs survive.
This isolates repeat use of a warmed scene. Caches beyond shader programs
may also be warm. A full normal playthrough may have warmed some of these
programs before this encounter.

Each row records the attempt and draw index, previous reporting overhead,
scene sync, time from sync to pre-draw and time from pre-draw to post-draw
in ms. The sum excludes reporting overhead. The pre-draw wait includes
engine and browser scheduling. Timed WebGL calls are a subset of these
intervals. The hook adds no explicit GPU synchronization. It counts program
links using sampler names in the generated GLSL. The sword shader uniquely
uses both film and plain. The sheet label can cover several materials.

Chromium 156 SwiftShader, 360×640 DPR 1, one paired run per profile.
Each entry below is a duration in ms.

| CPU | Rise | Draw 1 total | Draw 1 pre-to-post | Draw 2 total | Draw 2 wait for pre-draw | Median total draws 3–8 |
|---|---|---:|---:|---:|---:|---:|
| Normal | First |551.0|330.1|662.8|658.2|149.6|
| Normal | Repeat |190.5|2.0|129.1|125.8|134.5|
| 4× throttle | First |927.9|668.6|889.9|878.5|185.6|
| 4× throttle | Repeat |271.5|7.6|249.9|238.5|168.3|

Both first draws linked six sword and five sheet programs. Both repeats
linked zero. At 4×, shader and program status queries took 217.5 + 86.1 ms
during the first draw. Upload calls took 2.2 ms there. The second interval
was mostly before pre-draw and cannot be attributed to decoding or GPU work
from this trace alone. A useful next test is a controlled shader warmup
with total time charged to both the warmup and the encounter. Avoid adding
a startup stall just to move these costs. No physical phone measurement.

## Charging preparation to the same encounter

Use the same disposable export as above. Each launch runs in a fresh browser.
The order reverses for the second pair to reduce order bias.

```bash
set -eo pipefail
for trial in sword1 control1 control2 sword2; do
  WARM=${trial%?} CPU_RATE=4 CHROMIUM=/usr/bin/chromium \
    node tools/sword-cost/run.cjs "$d/build/web" >"$d/$trial.log"
done
python3 tools/sword-cost/warm.py "$d"/{sword1,control1,control2,sword2}.log
```

After 14 identical gun-phase steps including the five player loads, both
variants advance through six more gun-phase draws and eight rise draws.
In the first of the six, the sword trial binds the existing rise texture
to the two samplers with a zero-area box. The sword vertex shader maps
each layer to a single point. The normal gun-phase sync hides the quad on
the next draw. The probe checks that the movie has not started and the
quad is hidden before the boss goes down. No production code uses this path.

The reporter includes main-thread sampling overhead between draws. It
excludes the shared initial 14 draws, phase setup and final teardown. The
peak is the longest interval among the 14 measured draws. The setting
isolates one specific shader, with no earlier artillery warmup. Treat
differences in combined cost as exploratory on this small software-rendered
sample. The link counts provide a separate check of what moved.

Chromium 156 SwiftShader at 360×640, 4× CPU throttle. Durations in ms.

| Trial | Preparation | Prep peak | First two rise draws | All rise draws | Combined | Peak |
|---|---:|---:|---:|---:|---:|---:|
| Sword 1 |1778.4|495.3|1226.2|2512.0|4290.4|680.5|
| Control 1 |1806.1|410.1|1677.8|3172.1|4978.2|876.5|
| Control 2 |2614.7|620.6|1685.8|2764.0|5378.7|985.8|
| Sword 2 |2028.8|558.8|1638.5|2785.8|4814.6|867.9|

All six sword links moved to preparation in both trials. All five sheet
links remained on the rise. Peak intervals fell by 196 and 118 ms.
However, preparation peak increased 85 ms in pair one and the eight rise
draws took 22 ms longer in pair two. The second pair's entire combined gain
came from faster preparation despite extra work. Keep this experimental.
Before considering integration, test against ordinary artillery use, which
may already warm sheet programs. No physical phone measurements.
