#!/usr/bin/env bash
set -euo pipefail
base=bad73c13530a337fb13a72c00443424221f8f42c
mkdir -p build
d=$(mktemp -d build/jet.XXXXXX)
echo "$d"
mkdir -p "$d"/{src,stage,build/web}
for f in jet.gd jet.gdshader puffs.png; do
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
sed -i 's/^compress\/mode=.*/compress\/mode=4/;s/^mipmaps\/generate=.*/mipmaps\/generate=true/;s/^compress\/rdo_quality_loss=.*/compress\/rdo_quality_loss=1.0/;s/^detect_3d\/compress_to=.*/detect_3d\/compress_to=0/' "$d/stage/puffs.png.import"
run --import
sed -i '/^var puffs/a var sort_us:=0
/^ puffs.sort_custom/i\ var start:=Time.get_ticks_usec()
/^ puffs.sort_custom/a\ sort_us+=Time.get_ticks_usec()-start' "$d/stage/jet.gd"
sed '/^ vec2 p = UV/a\ if (dot(p,p)>0.251) { discard; }' "$d/stage/jet.gdshader" >"$d/stage/edge.gdshader"
cp tools/jet-cost/check.gd "$d/src/"
git show "$base:tools/bridge3d/bridge.gd" | sed -n -E '/^const (ANGLE|FOV|FOCAL|ZOOM|SLOPE|SCALE|DEPTH_SCALE|NEAR_Y|COMPRESSION|RUNWAY|WAVE_HALF|ENTRY_FEET|ENTRY_WIDTH|OPEN_ROAD)[=:]/p; /^func (world|foe_world|raider_feet|wave_width|approach)\(/,/^$/p' >>"$d/src/check.gd"
run --export-release Web
