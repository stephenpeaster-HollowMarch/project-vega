#!/usr/bin/env bash
set -eu
d=$(realpath "$1")
[[ "$d" == "$PWD"/build/film.* && -f "$d/stage/film.gd" ]] || exit 2
bash tools/film-residency/variant.sh "$d"
godot --headless --path "$d" --export-release Web >"$d/export.log" 2>&1
if grep -E '^ERROR|SCRIPT ERROR' "$d/export.log"; then exit 1; fi
