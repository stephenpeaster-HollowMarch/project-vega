# Shield entrance shader warmup experiment

Use a fresh disposable stage for 9bd18e5, Godot 4.7.2 with its Web
templates, Git LFS objects, Chromium and Playwright. Substitute the path
printed by the staging script.

```bash
export CHROMIUM=/usr/bin/chromium
bash tools/combat-films/stage.sh 9bd18e5
bash tools/film-warmup/run.sh build/combat.XXXXXX
python3 tools/film-warmup/results.py build/combat.XXXXXX/warm.jsonl
```

Four fresh pages in one Chromium process use stock, warm, warm, stock.
SwiftShader runs at 270×480 without additional CPU throttling. The
[combat driver](../combat-films/README.md) uses 60 recruits, all 24
visible allies, Vega and actual squad tracer emission. The disposable
stage leaves Sword.show and film selection unchanged. After 30 combat
frames and player preparation, freeze the inputs and settle for three
frames. For warm pages only, submit the existing boss quad for one
frame at the boss position with its shader box set to zero area.
No player is started in that step. Require extra draw calls and exact
same-page viewport byte equality before and during the warm draw.

Hide the quad and resume the fight for ten frames. Start a synthetic
sword bout at elapsed time zero so the existing selector chooses rise2.
Time through the first post-draw callback with the visible quad bound
to that video texture and playback past 30 ms. Record WebGL linkProgram
counts across the entire scene for setup and entry. Counts do not
measure compilation time. Setup includes one otherwise static frame.
Readbacks are outside the timed sections. Six combat intervals on
either side set the local baseline.

This is an isolated scheduling experiment. It excludes menus, input,
network, audio and a full simulation. Same-page pixel equality covers
the warm draw only. The software renderer cannot predict phone timings.

## Results

Intervals are milliseconds. Each page emitted 51 squad rounds across
the switch and following six frames. Every entry took two callbacks.

| Order | Setup | Links setup / entry | Entry | Worst entry gap | Neighbor median |
|---|---:|---:|---:|---:|---:|
| Stock | 5.7 | 0 / 11 | 1625.8 | 1161.8 | 266.4 |
| Warm | 166.3 | 6 / 5 | 767.5 | 431.7 | 225.1 |
| Warm | 171.1 | 6 / 5 | 1283.7 | 683.7 | 286.45 |
| Stock | 11.3 | 0 / 11 | 1189.0 | 667.9 | 294.05 |

One extra draw moved six links earlier in both pairs and added about
160 ms during setup. Entry improved by 858 ms in the first pair and
regressed by 95 ms in the second. Including setup, the differences
were −698 ms and +255 ms. Keep the existing game path. Warming during
active combat risks a new hitch. A follow-up should identify the five
remaining programs and separate decoder startup from other draws
before evaluating a loading-screen change on hardware.

## Identify the programs

Run against the same exported fixture. Keep the trace local because
it contains generated shader sources. Use fresh files on each run.

```bash
set -o pipefail
d=$(tail -1 build/combat.XXXXXX/path)
out=$(mktemp -d)
CHROMIUM=/usr/bin/chromium FILM_TRACE="$out/links" \
  node tools/sheet-upload/run.cjs "$d/build/web" film-warm | tee "$out/rows"
python3 tools/film-warmup/results.py "$out/rows"
python3 tools/film-warmup/links.py "$out/links" "$out/rows"
```

The optional hook records sources at shaderSource and resolves attached
shader objects at linkProgram without querying the driver. Compare the
full vertex and fragment source pairs as multisets across pages, including
duplicate counts, then classify by material identifiers. The assertions
are specific to 9bd18e5. Use uninstrumented runs for timing comparisons.

All four pages linked the same eleven distinct programs. The six moved
by warmup match sword.gdshader. All five still linked at entry match
siege.gdshader. Bridge.land_sword schedules four siege bursts when
down_at changes, including this fixture's first transition. The remaining
links therefore belong to effects rendering. This identifies the programs
but says nothing about how long video decoding took. Before warming
either material in production, test whether ordinary preceding gameplay
has already drawn those effects and measure first playback separately.
