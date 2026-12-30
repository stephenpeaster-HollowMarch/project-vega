# Ready button and Overdrive first use

Use Godot 4.7.2 with Web templates, Chromium, Playwright and the c0fc58d Git
object. Run from the repository root and substitute the printed directory.

```bash
CHROMIUM=/usr/bin/chromium bash tools/overdrive-cost/build.sh
python3 tools/overdrive-cost/results.py build/overdrive.XXXXXX/build/results.jsonl
```

The temporary export uses unchanged ready_call.gd, tall.gd, surge.gd,
surge shader and original textures. It uses the default lossless import
path. A state stub drives two identical activation cycles in each fresh page
with the PCK mounted. Pages select Vega, Nyx, Nyx and Vega for the UI.
The lightning probe always invokes Vega's surge separately. Nyx drops
charge without simulating her well. No game state or assets are edited.

The probe loads the scripts dynamically to isolate costs normally paid
during main and bridge preload. The first hidden sync loads the selected
hero's glass, word and light textures before any glass is drawn. Visible
sync, full charge and charge release are measured separately. The strike
starts at boost 5.0, then advances 80 simulated milliseconds before a
clear after two simulated seconds. The button remains visible during
the lightning test. Separate phases have idle frames between them.

Chromium runs SwiftShader at 270×480 with a 4× CPU throttle. Sync time
covers the phase's script calls. Time through draw includes sync and ends
at Godot frame_post_draw. It includes frame scheduling and excludes any
GPU work still pending. WebGL link counts flag program setup, without
attributing elapsed time to compilation. Texture memory uses Godot's
counter after three settle frames. No network, hardware GPU or phone
timings were measured. The strike is also the fixture's first 3D draw,
so a live battle may have already paid for some renderer initialization.

## Four-page medians

| Phase | Added texture MiB | First sync ms | First through draw ms | Repeat through draw ms | First program links |
|---|---:|---:|---:|---:|---:|
| Button script and arcs | 5.33 | 330.4 | 368.1 | — | 0 |
| Surge script and three batches | 6.02 | 310.4 | 343.4 | — | 0 |
| Hidden sync | 23.41 | 1872.3 | 1899.2 | 25.2 | 0 |
| Glass visible | 0 | 0.95 | 265.3 | 22.2 | 2 |
| Full charge | 0 | 0.15 | 72.8 | 33.8 | 1 |
| Release | 0 | 0.05 | 33.4 | 30.8 | 0 |
| Strike | 0 | 16.6 | 364.1 | 32.1 | 5 |
| Strike +80 ms | 0 | 1.6 | 28.6 | 29.9 | 0 |

All five uploads occurred before visibility. The first hidden sync took
1.71–2.33 seconds through draw. Preserve early loading and check where
that sync falls relative to interactive hero selection before moving it.
No further uploads or program links occurred in the second cycle.
The lightning added three draws over the two UI draws. Behind, front
and floor batches submitted 3/2/4 instances at onset and 2/2/8 after
80 ms, returning to zero on clear. The first strike ranged from 253 to
755 ms through draw. Measure program setup in a warmed battle before
considering an additional loading pass. No production changes.
