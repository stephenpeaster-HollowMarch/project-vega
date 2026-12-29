#!/bin/bash
# Export a private benchmark with no automated overrides in the player build.
set -eu
cd "$(dirname "$0")/../.."
d=$(bash tools/bridge3d/prepare.sh)
echo "$d"
cp tools/bridge3d/web_profile.gd "$d/"
printf '[gd_scene format=3]\n[ext_resource path="res://web_profile.gd" type="Script" id="1"]\n[node name="Profile" type="Node"]\nscript = ExtResource("1")\n' > "$d/profile.tscn"
sed -i 's|run/main_scene=.*|run/main_scene="res://profile.tscn"|' "$d/project.godot"
godot --headless --path "$d" --import > "$d/import.log" 2>&1
godot --headless --path "$d" --export-release Web > "$d/export.log" 2>&1
