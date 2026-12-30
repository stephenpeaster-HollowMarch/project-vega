# Wave 3 train residency and late mount

This is an isolated loading experiment. No production scripts, assets or packs
change. Use Godot 4.7.2 Web templates, Chromium, Playwright and Git objects
c0fc58d and 4dbc273. Supply a directory with both materialized train GLBs.
The build checks both LFS digests. Run from the repository root and replace
the temporary paths with those printed by each command.

```bash
export CHROMIUM=/usr/bin/chromium
bash tools/train-cost/build.sh /path/to/tools/bridge3d
bash tools/train-cost/late.sh build/train.XXXXXX
python3 tools/train-cost/results.py build/train.XXXXXX/build/results.jsonl build/late.YYYYYY/build/results.jsonl
```

## Dependency boundary

At c0fc58d, hazards.gd selects the train only for stage 2 (Wave 3).
barrier.gd assembles it on first use but preloads both scenes at script
load. In a disposable copy, replace both constants with held PackedScenes
populated at a simulated loading boundary before the first Wave 3 sync.
Keep barrier and laser materials, barriers.png, shared lighting, danger
marks, shader code and import remaps in the opening pack. The general
warning.ogg plays for earlier gates and other attacks. Only h_train.ogg
is exclusive to the train. Both use sound.gd's sample cache.

## Measurements

Four fresh Chromium pages alternate stock, deferred, deferred, stock.
All resources are in one mounted pack for this comparison. At 270×480
with SwiftShader and 4× CPU throttling, incremental Godot texture memory
after the barrier script and both early gates fell from 12.437 to 4.437
MiB. Both paths reached the same 12.437 MiB at the train. This saves
8 MiB before Wave 3 only. It excludes meshes and browser process memory.

Stock initialization took 1111 and 1476 ms synchronously. Deferred
initialization took 479 and 611 ms, then 701 and 675 ms to load both
scenes. Keep this work outside active play. First encounter assembly
still cost 114–306 ms across the four pages. The numbers describe a
software renderer and default import settings, with no phone inference.

Each page hashes the complete viewport after settling at 12 fixed
checkpoints, including both gates, both train sides, approach, close
pass and clear. Draw counts, cache state and all corresponding pixel
hashes matched expectations. The fixture calls the original hazard and
barrier code. It does not exercise the rest of the battle, smoke,
HUD, actual audio playback or campaign timing.

## Split pack verification

A second disposable export moves the two imported scenes, two skins and
train horn into a 4,284,880-byte raw pack fetched over loopback just
before the transition. These are isolated fixture bytes. See
[the earlier transfer audit](../music-ready/PAIRS.md) for the full-build
gzip estimate. The test checks that the two partitions reconstruct every
original entry, mounts without replacing files, checks both audio resource
durations and then warms the two models. The ordinary path passed 12
captures and direct Wave 3 passed 10, including a blank transition instead
of a lingering gate. Synchronous model loads after mount took 773 and
619 ms respectively. The loaded pack remains mounted.

For integration, gate both normal and direct starts on successful mount
and model preparation. Exercise a failed download, retry, and full battle
parity before adopting a production split. The test deliberately fails
closed on a missing pack. It provides no recovery UI.
