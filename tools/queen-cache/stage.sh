#!/usr/bin/env bash
set -euo pipefail
d=$(realpath "$1")
dest=$2
[[ "$d" == */build/bridge.?????? && -f "$d/stage/queen.glb" ]] || exit 2
mkdir "$dest"
cp -r "$d"/{src,assets,stage,.godot,project.godot,export_presets.cfg} "$dest/"
mkdir -p "$dest/build/web"
touch "$dest/build/.gdignore"
godot --headless --path "$dest" -s "$(realpath tools/queen-cache/bake.gd)"
test -s "$dest/stage/queen_cache.res"
