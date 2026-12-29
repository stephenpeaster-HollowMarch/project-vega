#!/bin/bash
# Never run this against a player build. Stage an independent test project.
set -eu
cd "$(dirname "$0")/../.."
d=$(bash tools/bridge3d/prepare.sh)
cp tools/bridge3d/{web_run,run_driver}.gd "$d/"
printf '[gd_scene format=3]\n[ext_resource path="res://web_run.gd" type="Script" id="1"]\n[node name="Check" type="Node"]\nscript = ExtResource("1")\n' > "$d/check.tscn"
sed -i 's|run/main_scene=.*|run/main_scene="res://check.tscn"|' "$d/project.godot"
echo "$d"
godot --headless --path "$d" --import > "$d/import.log" 2>&1
bash tools/bridge3d/fast_boss.sh "$d"
godot --headless --path "$d" -s tests/record.gd -- "$d/build/control.json"
godot --headless --path "$d" -s tests/replay.gd -- "$d/build/control.json"
godot --headless --path "$d" --export-release Web > "$d/export.log" 2>&1
python3 -B tools/bridge3d/split_web.py "$d/build/web" "$d/build/check"
