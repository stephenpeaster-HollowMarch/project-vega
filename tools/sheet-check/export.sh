#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/../.."
d=$(bash tools/bridge3d/prepare.sh)
echo "$d"
for sheet in allies raiders; do
  cp "$d/stage/$sheet.png" "$d/stage/control_$sheet.png"
done
cp tools/sheet-check/check.gd "$d/"
cat >"$d/check.tscn" <<'SCENE'
[gd_scene format=3]
[ext_resource path="res://check.gd" type="Script" id="1"]
[node name="Check" type="Node"]
script = ExtResource("1")
SCENE
sed -i 's@res://src/main.tscn@res://check.tscn@' "$d/project.godot"
godot --headless --path "$d" --import > "$d/import.log" 2>&1
timeout 30 godot --headless --path "$d" >&2
godot --headless --path "$d" --export-release Web > "$d/export.log" 2>&1
