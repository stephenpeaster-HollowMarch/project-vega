#!/usr/bin/env bash
set -eu
d=$(realpath "$1")
[[ "$d" == */build/bridge.?????? && -f "$d/stage/turns.png" && ! -e "$d/src/bounds.gd" ]] || exit 2
backup=$(mktemp "$d/build/bridge.XXXXXX")
cp "$d/stage/bridge.gd" "$backup"
trap 'mv "$backup" "$d/stage/bridge.gd"; unlink "$d/src/bounds.gd"' EXIT
cp tools/bridge3d/bridge.gd "$d/stage/"
cp tools/pickup-cost/bounds.gd "$d/src/"
timeout 30 godot --headless --path "$d" -s src/bounds.gd
