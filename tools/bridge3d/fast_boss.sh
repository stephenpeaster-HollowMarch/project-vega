#!/bin/bash
# Only for an imported disposable Web stage. Preserve resolution and mipmaps
# but skip lossless image decoding for the three deferred textures.
set -eu
bake="$(dirname "$0")/bake_queen.gd"
cp "$bake" "$1/tests/bake_queen.gd"
cd "$1"
for texture in stage/queen_Color_*.jpg.import stage/thresher_Color_*.jpg.import stage/thresher_NormalGL_*.png.import; do
 sed -i 's/^compress\/mode=.*/compress\/mode=3/' "$texture"
done
godot --headless --import > boss-import.log 2>&1
godot --headless -s tests/bake_queen.gd
godot --headless --import > boss-bake.log 2>&1
