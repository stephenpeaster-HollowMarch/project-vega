# Queen geometry cache diagnostic

This test reuses the unmodified stock constructor at build time to save
the converted ArrayMesh once. The disposable Web export swaps only its
initialization for a cached resource. Each instance keeps its own shader
material using the same skin and unit, while the mesh is shared. Posing,
shaders, gameplay, and the shipping export remain unchanged. Keep the
cache coupled to its own source stage. Never reuse it across revisions.

Use Godot 4.7.2 and a disposable stage and retained control as prepared
in tools/music-ready/BOUNDARY.md. Set d to the original bridge stage,
out to the directory containing the retained build. Use a fresh working
directory under the temporary stage for each test. Run from repo root.

```bash
set -eu
export CHROMIUM=/usr/bin/chromium CPU_RATE=1
unset LOCAL_ONLY
q=$(mktemp -d "$d/build/cache.XXXXXX")/sample
bash tools/queen-cache/stage.sh "$d" "$q"
python3 tools/queen-cache/probe.py "$q"
godot --headless --path "$q" --quit-after 3
godot --headless --path "$q" --export-release Web
node tools/queen-cache/run.cjs "$q/build/web"

candidate=$(mktemp -d "$d/build/cache.XXXXXX")/web
bash tools/queen-cache/campaign.sh "$d" "$candidate"
mkdir build/cached-clean
node build/profile.cjs "$candidate/retained" combined \
  >build/cached-clean/retained.jsonl 2>build/cached-clean/retained.log
python3 tools/queen-cache/verify.py "$out" "$candidate" build/pairs/2 build/cached-clean
```

## Constructor test

Each of six fresh Chromium pages loads both implementations, alternating
which is measured first in the order stock, cached, cached, stock, stock,
cached. Only the first includes cold dependency loading. The performance
timer starts just before loading the script. It excludes page startup,
network, and rendering. Native headless and all six Web checks matched
the serialized contents of every surface array, mesh bounds, primitive,
format, shader, skin, unit, visibility and cull margin. The mesh has
12,969 vertices and 59,892 indices. Two cached instances shared the
mesh and used independent paint resources. This checks geometry and
bindings, not a screenshot comparison.

| First constructor | Three load plus construction times in ms | Median ms |
| --- | --- | ---: |
| Original | 301.4, 304.5, 558.6 | 304.5 |
| Cached | 244.9, 210.9, 228.0 | 228.0 |

The original GLB scene is removed from the wave pack after export.
Only the replacement resource travels with the second wave. Keep the
original imported texture. The game still needs its distribution of
wave packs and the earlier loader diagnostics. This is not a deployable
standalone patch.

## Integrated result

Two cached campaigns won. The first included unused backup scripts
in its package, so the stage now excludes the build directory. The
clean export changed only the Queen script and removed the original
scene remap from the opening pack. Wave two replaced the scene with
the cache. Wave three had identical file contents. Total gzip transfer
fell from 113,455,437 to 113,257,749 bytes, including 196,913 bytes
saved in wave two.

The clean campaign matched the prior retained control's stage ticks,
recruit counts, victory and music sequence. Queen plus Hive setup took
182.1 ms versus 149.1–177.6 ms in three earlier controls. The first
cached run took 137.2 ms. The clean run had a 638.6 ms worst wave-two
hold frame and 590.5 ms overall p95 on desktop SwiftShader. Keep stock.
The isolated time reduction did not establish an in-game benefit.
Separate texture loading, Queen creation and Hive setup in a matched
test before considering integration. No physical phone was measured.

## Dependency breakdown

After generating a fresh comparison export, run the same browser test
with `BREAKDOWN=1`. The probe creates Siege before the timed region,
loads each texture separately and checks that the material uses that
resource. BBGROUPS reports five intervals in ms. Medians over three
pages per first constructor were as follows.

| First constructor | Skin | Queen load and build | Hive sheet | Hive script | Hive constructor |
| --- | ---: | ---: | ---: | ---: | ---: |
| Original | 50.7 | 188.8 | 56.3 | 45.3 | 10.2 |
| Cached | 48.6 | 72.7 | 52.1 | 40.1 | 5.1 |

All six geometry and texture checks passed. Queen timing here includes
the timing log. These standalone cold loads have different cache state
from a running campaign. Loading the Hive dependencies accounted for
more time than its constructor. Avoid changing its effect logic.

## Staging decision after the Hive test

The retained export's imported Queen scene is 622,057 bytes. The baked
mesh is 587,471 bytes, replacing the scene rather than shipping both.
The clean comparison saves 34,586 raw bytes for that replacement and
197,688 gzip bytes across the export. Hive uses the existing Siege mesh
for both its body batch and shade. There is no separate Hive geometry
conversion to bake or duplicate.

The five original cold steps in descending median cost were Queen script
plus construction (188.8 ms), Hive sheet (56.3), Queen skin (50.7), Hive
script (45.3), and Hive construction (10.2). None met an 8 ms budget.
The cached Queen step saved 116.1 ms in this isolated breakdown but still
took 72.7 ms. Even the cached test's 5.1 ms Hive constructor median
assumes its dependencies are resident. Do not rely on that as a bound.

The [early request experiment](../hive-warm/README.md) verified reuse
but the requests themselves blocked combat for 51.7–100.2 ms. Only
retrieval of the completed requests took under 1 ms. Keep the current
Web path until there is a proven way to move the work outside play.
