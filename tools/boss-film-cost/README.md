# Sword film playback budget

Isolated Godot 4.7.2 single-thread Web export at c0fc58d. Use Linux,
ffprobe, Playwright, Chromium and the standard Godot Web template.
The build uses a dedicated build/sword-cost directory. Use a clean
directory and keep the output local.

```bash
set -eu
export CHROMIUM=/usr/bin/chromium CPU_RATE=1
bash tools/boss-film-cost/build.sh
d=build/sword-cost
for trial in plain1 shield1 shield2 plain2; do
  node tools/boss-film-cost/run.cjs "$d/build/web" "${trial%?}" >"$d/$trial.jsonl"
done
python3 tools/boss-film-cost/results.py "$d"
```

The fixture includes all eleven files to run both lists with identical
page bytes. The branch's normal preparation script ships the shield
list, which replaces rise with rise2 and adds five more clips. The
historical list is a comparison only. Bytes below sum the selected
OGV files, excluding Web packaging and transfer compression.

Each fresh 270×480 SwiftShader page uses the original Sword.prepare
once per draw and retains all prepared players. Play each once in list
order with looping disabled and stop before starting another. Ready
means the first post-draw observation of a valid texture with stream
position above 30 ms, based on the game's handoff threshold. It includes
stop, play, decoding and scheduling. It does not measure presentation
to the screen. The probe skips the live shader, battle, seeks, and
overlap while handing off players. It checks expected dimensions, duration,
exclusive playback and stream cache eviction after Sword.drop.

| Metric | Plain (5) | Shield (10) |
| --- | ---: | ---: |
| Selected bytes | 9,672,781 | 17,153,690 |
| Summed prepare ms, two runs | 186.5 / 166.1 | 282.1 / 203.0 |
| Single prepare range ms | 15.3–48.0 | 9.8–53.2 |
| Ready range ms | 41.1–172.1 | 40.4–105.4 |
| Peak added texture MiB | 25.21 | 44.30 |
| Stopped but held MiB | 18.91 | 33.22 |
| After drop, added texture MiB | 0 | 0 |
| Peak browser group PSS MiB | 574.5 / 574.4 | 618.5 / 618.1 |
| After drop browser group PSS MiB | 547.2 / 547.5 | 586.5 / 586.3 |

Texture peaks occurred before playback. Browser proportional set size
covers the entire Chromium process group sampled every 500 ms, including
the mounted pack. It may miss short spikes. The higher post-drop process
footprint does not by itself demonstrate a leak. No physical phone data.

Keep preparation ahead of combat handoffs. One-at-a-time playback still
holds ten textures. If memory is tight, investigate releasing rise2 only
after its final handoff and verify no replay or restart needs it again.
Its initial allocation was 3.77 MiB, smaller after playback. Avoid moving
cold preparation onto the shield break. No production changes.
