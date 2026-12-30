#!/usr/bin/env bash
set -euo pipefail
base=307c030f513d3f115a13820b62e36738fa58e3c1
mkdir -p build
d=$(mktemp -d build/film.XXXXXX)
echo "$d"
mkdir -p "$d"/{src,stage,build/web}
for f in {vega,nyx}_{bare,play,scene,hip}.png {vega,nyx}_film.json light.gdshaderinc film.gdshader film.gd; do
 git show "$base:tools/bridge3d/$f" >"$d/stage/$f"
done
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
sed -i -e 's@^compress/mode=.*@compress/mode=4@' -e 's@^mipmaps/generate=.*@mipmaps/generate=true@' -e 's@^compress/rdo_quality_loss=.*@compress/rdo_quality_loss=1.0@' -e 's@^detect_3d/compress_to=.*@detect_3d/compress_to=0@' "$d"/stage/*.png.import
run --import
