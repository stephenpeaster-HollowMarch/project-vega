# Soldier texture parity, 542048b

Use Godot 4.7.2 with matching Web templates and a disposable prepared
stage with the original import settings and its release Web export.
The probe builds a separate tiny project. It never edits the source stage.

```bash
bash tools/phone-profile/mips/build.sh "$stage"
# Use the printed directory as $dir
CHROMIUM=/usr/bin/chromium node tools/sheet-upload/run.cjs "$dir/build/web" mips >"$dir/rows"
python3 -B tools/phone-profile/mips/check.py "$dir" "$stage/build/web/index.pck"
```

Two Chromium SwiftShader pages compare the runtime path from bridge.gd
soldier (get_image, generate_mipmaps, ImageTexture) with importing the
same PNGs with mipmaps/generate enabled. The hook snapshots the byte
view before each WebGL upload and compares the level, internal format,
dimensions, RGBA8 format and all channels through 1×1. Results record
level, width, height, changed bytes, changed alpha bytes and maximum
absolute channel error. The checker requires all zeros for the last
three and validates the original compressed entries against the full
game pack. Test-only readbacks and comparisons preclude timing claims.

| Sheet | Levels including base | Changed bytes | Trim | Original bytes | Imported bytes | Increase |
|---|---:|---:|---:|---:|---:|---:|
| Raiders | 11 | 0 | 48 | 263606 | 378462 | 114856 |
| Allies | 12 | 0 | 0 | 4488070 | 6496996 | 2008926 |

These are texture entry sizes excluding metadata and padding. Replacing
both would add 2,123,782 bytes. For raiders retain the entire sheet
and the same mesh factor (1 − 48/256 = 0.8125). Recompute trim at
build time if the source changes. The body and depth crowd paths can
use the same chain. Test the enemy sheet first.

**Do not blindly replace allies.png.** prize.gd binds the original
base-only sheet. prize.gdshader uses implicit LOD for the soldier and
explicit LOD 3 for its shadow. New levels can change both. Keeping a
separate original for the prize and adding both baked crowd textures
would instead add 6,611,852 bytes over stock. Verify the prize body
and shadow against the original before using a shared mip chain.
Upload equivalence alone establishes neither rendered frame parity nor
a phone startup improvement. No production edits.
