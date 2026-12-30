#!/usr/bin/env bash
set -eu
d=$(realpath "$1")
[[ "$d" == */build/bridge.?????? && -f "$d/stage/troops.png" && ! -e "$d/src/road_check.gd" ]] || exit 2
grep -q 'res://src/main.gd' "$d/src/main.tscn"
backup=$(mktemp "$d/build/entry.XXXXXX")
cp "$d/src/main.tscn" "$backup"
trap 'mv "$backup" "$d/src/main.tscn"; unlink "$d/src/road_check.gd"' EXIT
cp tools/road-residency/check.gd "$d/src/road_check.gd"
sed 's@src/main.gd@src/road_check.gd@' "$backup" >"$d/src/main.tscn"
godot --headless --path "$d" --export-release Web >"$d/road-export.log" 2>&1
if grep -E '^ERROR|SCRIPT ERROR' "$d/road-export.log"; then exit 1; fi
