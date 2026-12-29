#!/usr/bin/env bash
# Only touch the fresh disposable project returned by the staging helper.
set -eu
cd "$(dirname "$0")/../.."
d=$(bash tools/bridge3d/prepare.sh)
echo "$d"
godot --headless --path "$d" --import >"$d/import.log" 2>&1
cp tools/film-profile/wave.gd "$d/stage/"
grep -q 'res://src/main.gd' "$d/src/main.tscn"
sed -i 's@res://src/main.gd@res://stage/wave.gd@' "$d/src/main.tscn"
godot --headless --path "$d" --export-release Web >"$d/wave.log" 2>&1
if grep -q 'var reels:Array' "$d/src/arcade.gd"; then
  cp tools/film-profile/{continue,transition}.gd "$d/stage/"
  mkdir -p "$d/build/video"
  cat >"$d/src/main.tscn" <<'SCENE'
[gd_scene format=3]
[ext_resource path="res://stage/continue.gd" type="Script" id="1"]
[node name="ContinueCheck" type="Node"]
script = ExtResource("1")
SCENE
  godot --headless --path "$d" --export-release Web "$d/build/video/index.html" >"$d/video.log" 2>&1
  mkdir -p "$d/build/transition"
  sed -i 's@stage/continue.gd@stage/transition.gd@' "$d/src/main.tscn"
  godot --headless --path "$d" --export-release Web "$d/build/transition/index.html" >"$d/transition.log" 2>&1
fi
