#!/usr/bin/env bash
set -euo pipefail
mkdir -p build
d=$(mktemp -d "$PWD/build/film.XXXXXXXX")
mkdir -p "$d/src" "$d/build/web"
cp project.godot export_presets.cfg "$d/"
cp src/main.tscn "$d/src/"
cp tools/film-cost/probe.gd "$d/src/main.gd"
# Timing proxy only. Retain the existing footage at native height and cadence.
ffmpeg -loglevel error -i tools/bridge3d/sword_rise.ogv -an -t 10 -vf crop=756:1344 -c:v libtheora -q:v 7 "$d/test.ogv"
test "$(ffprobe -v error -select_streams v -show_entries stream=width,height,r_frame_rate -of csv=p=0 "$d/test.ogv")" = "756,1344,24/1"
godot --headless --path "$d" --import >"$d/import.log" 2>&1
godot --headless --path "$d" --export-release Web >"$d/export.log" 2>&1
if grep -E '^ERROR|SCRIPT ERROR' "$d"/{import,export}.log >&2; then exit 1; fi
echo "$d"
