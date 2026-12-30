# Later-wave sheet loading

Use a disposable Godot 4.7.2 Web stage, Node with Playwright, Chromium
and Python 3. The optional RSS sampler uses Linux procfs. This probe
replaces the local export's entry point. Never distribute it.

```bash
set -eu
mkdir -p build
d=$(bash tools/bridge3d/prepare.sh)
godot --headless --path "$d" --import
bash tools/bridge3d/compress.sh "$d"
godot --headless --path "$d" --import
bash tools/army-load/stage.sh "$d"
export CHROMIUM=/usr/bin/chromium CPU_RATE=4
unset RSS
for k in batch1 split1 split2 batch2 split3 batch3 batch4 split4; do
  if [[ $k == split3 ]]; then export RSS=1; fi
  node tools/army-load/run.cjs "$d/build/web" "${k%?}" >"$d/$k.log"
done
python3 tools/army-load/report.py "$d"/{batch1,split1,split2,batch2}.log
python3 tools/army-load/report.py "$d"/{split3,batch3,batch4,split4}.log
```

Each fresh browser times first synchronous loads from an already available
pack. The batch requests all three in one frame. Split allows five settling
frames after each measured frame. The probe checks cold cache state, GL
allocations and the identity of all three resources in the game's troop
script and materials. There are no gameplay draws or controls competing
for time. These isolated costs do not predict total game startup, actual
device FPS or the exact savings of a production scheduling change.

## Chromium SwiftShader, 4× CPU throttling, 7fefb70

The unloaded median interval was 16.45–16.55 ms. In two batch trials the
three loads took 282.3 and 440.8 ms combined. The corresponding intervals
through post-draw were 294.0 and 455.6 ms. Split timings below in ms.

| Sheet | Load A / B | Interval A / B | Imported bytes | Additional texture bytes |
|---|---:|---:|---:|---:|
| march2 | 83.5 / 82.1 | 95.1 / 93.2 | 158,872 | 524,368 |
| march3 | 33.9 / 31.0 | 60.7 / 52.0 | 192,521 | 524,368 |
| troops | 182.4 / 175.9 | 195.9 / 188.6 | 1,247,062 | 2,796,240 |

Order is fixed, so the first load can include transcoder initialization.
All three used BPTC RGBA (0x8E8C) with mipmaps. Both schedules retained
3,844,976 texture bytes after all loads. Other WebGL targets may choose
different formats. Keeping the same pack also keeps the download size.

Separate memory trials sampled the resident set of Chromium renderer
processes at nominal 5 ms intervals starting before the baseline frames.
Godot static memory counters returned zero in this Web release. Renderer
RSS can include unrelated heap activity, can miss transient allocations
and excludes the separate GPU process. Do not add texture bytes to it.

| Schedule | Sampled peak MiB | Increase over initial MiB |
|---|---:|---:|
| Batch | 541.79 / 531.86 | 13.34 / 22.39 |
| Split | 532.54 / 527.81 | 15.41 / 28.90 |

Different starting footprints and noisy RSS leave no clear peak benefit.
Avoid scheduling synchronous loads in active combat. Keep the existing
preloads until a noninteractive or asynchronous alternative is measured.
