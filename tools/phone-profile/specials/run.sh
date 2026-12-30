#!/usr/bin/env bash
set -eu
stage=$(tail -1 "$1/path")
out=$(mktemp -d "$PWD/build/nyx.XXXXXX")
echo "$out"
cp tools/phone-profile/specials/nyx.gd.inc "$out/nyx.gd"
godot --headless --path "$stage" -s "$out/nyx.gd" >"$out/log" 2>&1
python3 tools/phone-profile/specials/check.py "$out/log"
