#!/usr/bin/env bash
set -euo pipefail
base=db9557e02fec7e63177e3516280a005cce3b1773
mkdir -p build
d=$(mktemp -d build/flood.XXXXXX)
echo "$d"
mkdir -p "$d"/{src,stage,build/web}
for f in gold.glb gold_sky.png coin_relief.png coins.gd coins.gdshader digit.gdshader coin_shade.gdshader gold.gdshaderinc light.gdshaderinc; do
 git show "$base:tools/bridge3d/$f" >"$d/stage/$f"
done
if grep -aq "^version https://git-lfs" "$d/stage/gold.glb"; then
 git show "$base:tools/bridge3d/gold.glb" | git lfs smudge tools/bridge3d/gold.glb >"$d/stage/gold.glb"
fi
for f in project.godot export_presets.cfg; do
 git show "$base:$f" >"$d/$f"
done
sed -i '/^\[rendering\]$/a textures/vram_compression/import_s3tc_bptc=true\ntextures/vram_compression/import_etc2_astc=true' "$d/project.godot"
cat >"$d/src/main.tscn" <<'SCENE'
[gd_scene format=3]
[ext_resource path="res://src/check.gd" type="Script" id="1"]
[node name="Cost" type="Node3D"]
script = ExtResource("1")
SCENE
run() {
 godot --headless --path "$d" "$@" >>"$d/log" 2>&1
 if grep -E '^ERROR|SCRIPT ERROR' "$d/log" >&2; then exit 1; fi
}
echo 'extends Node3D' >"$d/src/check.gd"
run --import
git show "$base:src/jackpot.gd" | sed -n '1p;/^const \(RUN\|HIT\|BURST\|CALL\|HOP\|SCORE_AT\):/p;/^static var /p;/^static func \(shown\|first\|power\)(/p;/^static func counted(/,/^ return /p;/^static func spread(/,/^ return /p' >"$d/src/jackpot.gd"
if [[ ${PATCHED:-0} == 1 ]]; then cp tools/bridge3d/coins.gd "$d/stage/"; fi
cp tools/coin-flood/check.gd "$d/src/"
run --export-release Web
