# Deferred stage construction, 571.2

Use a disposable bridge3d prepare.sh project at dd63f7b, the revision
introducing deferred construction. Leave save_records enabled. After
import, from the profiling checkout with an absolute stage path:

```bash
python3 tools/phone-profile/stage/instrument.py "$stage"
godot --headless --path "$stage" --export-release Web "$stage/build/web/index.html"
BOOT_STAGE=1 CHROMIUM=/usr/bin/chromium node tools/phone-profile/run.cjs \
  "$stage/build/web" "$early" > "$out"
python3 tools/phone-profile/stage/report.py "$out"
```

Set early to the corresponding early_shaders.js and out to a fresh local
results file. Only instrument a fresh copy once. The trace uses the
plain export with idle film, screen and trace interfaces. The second
page uses the first page's program list in the same browser. This
does not simulate a full website cache, real device or network.

## Measurements

Godot 4.7.2 Web, Chromium SwiftShader at 384 × 680. Local fixture
overlaid the deferred-load revision's changed resources on the earlier
542048b prepared stage, regenerated the 133-part manifest, reimported
and exported the pack with the same Web engine. Both samples reached
the menu first, then completed without a forced start. One pair only.
Times in milliseconds, measured from after the last part load through
release of the temporary resource references.

| Work | First page | Reused program list |
| --- | ---: | ---: |
| Entire build | 653.1 | 1125.1 |
| Soldier atlases, meshes and instance allocation | 119.3 | 422.9 |
| Boss mesh conversion, partition and joints | 167.4 | 151.0 |
| Supply tracks and dependent systems | 148.4 | 123.9 |
| Deck | 52.5 | 132.7 |
| Nyx rig setup | 50.7 | 107.6 |
| Vega rig setup | 44.5 | 85.2 |
| Time after probe until next animation callback | 7283.0 | 7601.9 |

The final row is outside the build. It includes possible engine, renderer
and scheduling waits. Do not label it GPU time. The reported 417 ms
frame was not reproduced here. Do not scale these results to it.
Clock reads are inclusive of engine calls and any stalls within them.

## Proposed scheduling for review

Keep the existing ordered file loader. Replace the single final build
with a resumable ordered job list. Keep the partial stage hidden and
unpublished until complete. Disable processing and camera takeover
during assembly. Keep references alive and run final attach, viewport
quality and publication together. Check readiness before all consumers.
An immediate start should drain the same jobs synchronously exactly once.

Start with independent enemy and ally setup. Split image acquisition,
trim scan, mip generation and texture upload to identify indivisible
work. Test precomputed identical mip levels before considering a swap.
For the boss, retain vertex order and chunk the bounds, transform and
triangle partition loops by cursor, then assemble one joint per job.
For supplies split lane construction, mines, slats, gems and goods in
existing order. Keep deck and the two rigs in separate jobs. Check the
existing slice deadline after each job, including the last file load.
A deadline cannot interrupt a single expensive engine call.

Before integration compare frame hashes, child order, material and mesh
data, replay, immediate-start and interrupted-load paths. Measure both
menu input delay and first playable frame, including the long post-build
interval. No runtime changes are included here.
