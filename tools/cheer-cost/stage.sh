#!/usr/bin/env bash
set -euo pipefail
rev=13d3df0ccf247cdd5651f2d1f403e087f67bd3d3
mkdir -p build
d=$(mktemp -d build/cheer.XXXXXX)
echo "$d"
mkdir -p "$d"/{src,stage,build/web}
for f in allies.png allies_cheer.png raiders.png light.gdshaderinc crowd.gdshader; do
 git show "$rev:tools/bridge3d/$f" >"$d/stage/$f"
done
for f in project.godot export_presets.cfg; do
 git show "$rev:$f" >"$d/$f"
done
sed -i '/^\[rendering\]$/a textures/vram_compression/import_s3tc_bptc=true\ntextures/vram_compression/import_etc2_astc=true' "$d/project.godot"
cat >"$d/src/main.tscn" <<'SCENE'
[gd_scene format=3]
[ext_resource path="res://src/check.gd" type="Script" id="1"]
[node name="Cost" type="Node3D"]
script = ExtResource("1")
SCENE
cp tools/cheer-cost/check.gd "$d/src/"
git show "$rev:tools/bridge3d/bridge.gd" | sed -n '/^func surface(/,/^$/p; /^func soldier_quad(/,/^$/p; /^func soldier(/,/^$/p' >>"$d/src/check.gd"
run() {
 godot --headless --path "$d" "$@" >>"$d/log" 2>&1
 if grep -E '^ERROR|SCRIPT ERROR' "$d/log" >&2; then exit 1; fi
}
run --import
sed -i -e 's@^compress/mode=.*@compress/mode=4@' -e 's@^mipmaps/generate=.*@mipmaps/generate=true@' -e 's@^compress/rdo_quality_loss=.*@compress/rdo_quality_loss=1.0@' -e 's@^detect_3d/compress_to=.*@detect_3d/compress_to=0@' "$d/stage/allies_cheer.png.import"
run --import
run --export-release Web
