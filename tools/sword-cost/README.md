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
