#!/bin/bash
# Stores model textures in the formats phone and desktop GPUs read directly,
# at about a quarter of the memory. Run on a staged project after its first
# import. Sheets that scripts read back as images stay as they are.
set -e
cd "$1"
grep -q import_etc2_astc project.godot || sed -i 's/^\[rendering\]$/[rendering]\ntextures\/vram_compression\/import_s3tc_bptc=true\ntextures\/vram_compression\/import_etc2_astc=true/' project.godot
for file in stage/*_*-*-*-*-*.png.import stage/*_*-*-*-*-*.jpg.import stage/island.png.import stage/allies_hit.png.import stage/vega_play.png.import stage/vega_scene.png.import stage/goods.png.import stage/join.png.import; do
 [ -f "$file" ] || continue
 sed -i 's/^compress\/mode=.*/compress\/mode=2/; s/^mipmaps\/generate=.*/mipmaps\/generate=true/; s/^detect_3d\/compress_to=.*/detect_3d\/compress_to=0/' "$file"
done
