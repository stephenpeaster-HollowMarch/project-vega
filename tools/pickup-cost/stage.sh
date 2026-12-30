#!/usr/bin/env bash
set -eu
d=$(realpath "$1")
[[ "$d" == */build/bridge.?????? && -f "$d/stage/turns.png" ]] || exit 2
backup=$(mktemp -d "$d/build/mask.XXXXXX")
cp "$d/src/main.tscn" "$d/src/goods_mask.gdshaderinc" "$d/stage/bridge.gd" "$backup/"
for f in compare.gd old_mask.gdshaderinc old_well.gdshader old_dark_world.gdshader; do test ! -e "$d/src/$f"; done
trap 'cp "$backup"/{main.tscn,goods_mask.gdshaderinc} "$d/src/"; cp "$backup/bridge.gd" "$d/stage/"; for f in compare.gd old_mask.gdshaderinc old_well.gdshader old_dark_world.gdshader; do unlink "$d/src/$f"; done' EXIT
git show bad73c1:src/goods_mask.gdshaderinc >"$d/src/old_mask.gdshaderinc"
for f in well dark_world; do
 sed 's/goods_mask.gdshaderinc/old_mask.gdshaderinc/' "$d/src/$f.gdshader" >"$d/src/old_$f.gdshader"
done
cp src/goods_mask.gdshaderinc "$d/src/"
cp tools/bridge3d/bridge.gd "$d/stage/"
cp tools/pickup-cost/check.gd "$d/src/compare.gd"
sed -i 's@src/main.gd@src/compare.gd@' "$d/src/main.tscn"
godot --headless --path "$d" --export-release Web >"$d/mask-export.log" 2>&1
if grep -E '^ERROR|SCRIPT ERROR' "$d/mask-export.log"; then exit 1; fi
