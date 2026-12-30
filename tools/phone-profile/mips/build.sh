#!/usr/bin/env bash
set -euo pipefail
src=$1
dir=$(mktemp -d "$PWD/build/mips.XXXXXX")
echo "$dir"
mkdir -p "$dir"/{stage,baked,build/web}
touch "$dir/build/.gdignore"
cp "$src/export_presets.cfg" "$dir"
cp tools/phone-profile/mips/probe.gd.inc "$dir/probe.gd"
cat >"$dir/project.godot" <<'GODOT'
config_version=5
[application]
run/main_scene="res://main.tscn"
[rendering]
renderer/rendering_method="gl_compatibility"
GODOT
cat >"$dir/main.tscn" <<'SCENE'
[gd_scene format=3]
[ext_resource path="res://probe.gd" type="Script" id="1"]
[node name="Probe" type="Node"]
script = ExtResource("1")
SCENE
for name in raiders allies; do
  cp "$src/stage/$name.png" "$dir/stage/"
  cp "$src/stage/$name.png.import" "$dir/stage/"
  cp "$src/stage/$name.png" "$dir/baked/"
  sed -e '/^uid=/d' -e '/^path=/d' -e '/^dest_files=/d' -e 's|res://stage/|res://baked/|g' -e 's/^mipmaps\/generate=false/mipmaps\/generate=true/' "$src/stage/$name.png.import" >"$dir/baked/$name.png.import"
done
godot --headless --path "$dir" --import >"$dir/build/import.log" 2>&1
godot --headless --path "$dir" --export-release Web >"$dir/build/export.log" 2>&1
grep -H '^mipmaps/generate' "$dir"/*/*.import
