#!/bin/bash
set -eu
cd "$(dirname "$0")/../.."
d=$(bash tools/bridge3d/prepare.sh)
echo "$d"
cp tools/bridge3d/web_cpu.gd "$d/"
printf '[gd_scene format=3]\n[ext_resource path="res://web_cpu.gd" type="Script" id="1"]\n[node name="CPU" type="Node"]\nscript = ExtResource("1")\n' > "$d/cpu.tscn"
sed -i 's|run/main_scene=.*|run/main_scene="res://cpu.tscn"|' "$d/project.godot"
# Instrument the staged draw callback only. Do not ship timers to players.
sed -i '/^func _draw():$/a\ var start_us:=Time.get_ticks_usec()\n draw_profile_scene()\n print("CPU draw us ",Time.get_ticks_usec()-start_us)\n\nfunc draw_profile_scene():' "$d/src/main.gd"
godot --headless --path "$d" --import > "$d/import.log" 2>&1
godot --headless --path "$d" --export-release Web > "$d/export.log" 2>&1
