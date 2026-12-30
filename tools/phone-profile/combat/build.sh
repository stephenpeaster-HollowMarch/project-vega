#!/usr/bin/env bash
set -eu
# Use only a disposable boot508 stage. Keep the original Web export.
d=$(tail -1 "$1/path")
[[ "$d" == "$PWD"/build/*/build/bridge.?????? ]] || exit 2
out=$(mktemp -d "$PWD/build/poses.XXXXXX")
echo "$out"
mkdir "$out/web"
cp "$d"/build/web/index.{js,html,wasm,png,icon.png,audio.worklet.js,audio.position.worklet.js} "$out/web"
test ! -e "$d/src/pose_probe.gd"
cp "$d/src/main.tscn" "$out/main.orig"
trap 'cp "$out/main.orig" "$d/src/main.tscn"; rm -f "$d/src/pose_probe.gd" "$d/src/pose_probe.gd.uid"' EXIT
cp tools/phone-profile/combat/probe.gd.inc "$d/src/pose_probe.gd"
sed -i 's@src/main.gd@src/pose_probe.gd@; /save_records/d' "$d/src/main.tscn"
godot --headless --path "$d" --check-only -s src/pose_probe.gd
godot --headless --path "$d" --export-pack Web "$out/web/index.pck" >"$out/export.log" 2>&1
