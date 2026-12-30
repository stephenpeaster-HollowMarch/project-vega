#!/usr/bin/env bash
set -eu
d=$(realpath "$1")
[[ "$d" == */build/bridge.?????? && -f "$d/stage/troops.png" && ! -e "$d/src/belt_check.gd" ]] || exit 2
test ! -e "$d/stage/bounded.gdshader"
grep -q 'res://src/main.gd' "$d/src/main.tscn"
backup=$(mktemp "$d/build/entry.XXXXXX")
cp "$d/src/main.tscn" "$backup"
trap 'mv "$backup" "$d/src/main.tscn"; unlink "$d/src/belt_check.gd"; unlink "$d/stage/bounded.gdshader"' EXIT
sed -e 's/^  float soft = /  float soft = 0.0;\n  if (local.x >= 0.0 \&\& local.x <= 1.0 \&\& local.y <= 1.0) soft = /' \
    -e '/^  if (local.x < 0.0 .* soft = 0.0;/d' "$d/stage/goods.gdshader" >"$d/stage/bounded.gdshader"
grep -q 'local.y <= 1.0) soft =' "$d/stage/bounded.gdshader"
cp "tools/side-cost/${2:-check}.gd" "$d/src/belt_check.gd"
sed 's@src/main.gd@src/belt_check.gd@' "$backup" >"$d/src/main.tscn"
godot --headless --path "$d" --export-release Web >"$d/belt-export.log" 2>&1
if grep -E '^ERROR|SCRIPT ERROR' "$d/belt-export.log"; then exit 1; fi
