# Victory trim and Web asset inventory

Run from the repository root with Godot 4.7.2 Web templates, Playwright,
Chromium, Pillow, NumPy and the referenced Git objects. Substitute the
directory printed by the first command.

```bash
CHROMIUM=/usr/bin/chromium bash tools/asset-audit/build.sh
python3 tools/asset-audit/trim.py build/trim.XXXXXX
python3 tools/asset-audit/inventory.py path/to/index.pck >build/inventory.tsv
```

## Trimming scene sheets

The comparison exports the two original scene PNGs and film JSONs from
the parent of 73a2cdf alongside the trimmed versions at 73a2cdf. Default
lossless imports, with the optional sharp fall disabled. Payload includes
the imported texture, import remap and film JSON. Gzip estimates compress
each group separately at level 6. Index, alignment, unrelated changes
and whole-pack compression effects are excluded.

| Hero | Before bytes | After bytes | Payload saved | Texture saved |
|---|---:|---:|---:|---:|
| Vega | 5,505,207 | 1,903,700 | 3,601,507 | 20.37 MiB |
| Nyx | 5,407,332 | 2,597,123 | 2,810,209 | 15.58 MiB |

Both together saved 6,411,716 payload bytes, approximately 6,392,964
gzip bytes. Two Web pages in opposite load order showed the same Godot
texture memory deltas and one upload per sheet. Combined savings of
35.96 MiB apply only when both scene sheets are resident. This measures
texture allocation, not browser process memory or phone performance.

The removed win sequences contained 104 and 70 frames. All 43 Vega
and 44 Nyx retained hop/fall rectangles matched in size, placement
offsets, scale, alpha and RGB wherever alpha was nonzero. RGB changed
at 200,973 and 214,418 fully transparent source pixels respectively.
Filtering and mip edges therefore still need in-game parity checks.

## Inventory at 4c464cf

Use the all_resources Web export from the [fire benchmark](../fire-cost/README.md).
The harness changes script execution. The inventory instead inspects the
pack's payloads and consults the original Git scripts for references.
Counts and bytes exclude remaps and indexes.

| Type | Count | Bytes |
|---|---:|---:|
| Textures including model maps | 80 | 127,991,198 |
| Video | 18 | 29,944,384 |
| Audio | 117 | 6,816,663 |

All 18 packaged clips match eight arcade and ten shield names. The
legacy sword rise is already absent. The 1,434,958-byte hive.png is
preloaded by hive.gd even though the default crimson selection uses
hive_crimson.png. Keep the dependency unless the fallback load is
changed and alternate paths are tested. Other sheets include dynamic
hero selection, model dependencies and developer options.

No playback call was found for these eight effect payloads, totaling
138,920 bytes. The TSV lists all assets by byte count.

| Effect | Bytes |
|---|---:|
| stage_clear | 32,491 |
| defeated | 25,331 |
| defeat | 22,687 |
| milestone | 18,495 |
| overdrive | 12,995 |
| pickup | 10,407 |
| click | 8,483 |
| crunch | 8,031 |

The overdrive music cue uses m_overdrive. The milestone method uses
hero cheers and hundred. Pickup and crunch have cooldown entries.
The scanner accounts for generated countdown, step, music and hero
voice names. This is a static shortlist. It cannot prove unreachability
for dynamic, external or replay paths. Do not remove files on this
evidence alone. No shipping assets or game behavior changed.
