#!/usr/bin/env bash
set -eu
# Use only a disposable boot508 stage. Keep the original Web export.
d=$(tail -1 "$1/path")
[[ "$d" == "$PWD"/build/*/build/bridge.?????? ]] || exit 2
out=$(mktemp -d "$PWD/build/poses.XXXXXX")
echo "$out"
mkdir "$out/web"
cp -l "$d"/build/web/index.{js,html,wasm,png,icon.png,audio.worklet.js,audio.position.worklet.js} "$out/web"
test ! -e "$d/src/pose_probe.gd"
cp "$d/src/main.tscn" "$out/main.orig"
cp "$d/stage/sword.gd" "$out/sword.orig"
trap 'cp "$out/sword.orig" "$d/stage/sword.gd"; cp "$out/main.orig" "$d/src/main.tscn"; rm -f "$d/src/pose_probe.gd" "$d/src/pose_probe.gd.uid"' EXIT
if [[ ${2:-poses} == films ]]; then
  sed '/^ JavaScriptBridge.eval("window.beginCombat()")/,$d' tools/phone-profile/combat/probe.gd.inc >"$d/src/pose_probe.gd"
  cat tools/phone-profile/combat/films.gd.inc >>"$d/src/pose_probe.gd"
  sed -i '/^func choose(b)/i var probe_key:=""
/^func choose(b)/a\ if probe_key!="": return [probe_key,-1.0]' "$d/stage/sword.gd"
elif [[ ${2:-poses} == effects ]]; then
  sed '/^ for wave in 3:/,$d' tools/phone-profile/combat/probe.gd.inc >"$d/src/pose_probe.gd"
  cat tools/phone-profile/combat/effects.gd.inc >>"$d/src/pose_probe.gd"
elif [[ ${2:-poses} == nyx ]]; then
  cat tools/phone-profile/specials/web.gd.inc >"$d/src/pose_probe.gd"
  sed -n '/^func setup(/,/^func trial(/{ /^func trial(/!p; }' tools/phone-profile/specials/nyx.gd.inc >>"$d/src/pose_probe.gd"
else
  cp tools/phone-profile/combat/probe.gd.inc "$d/src/pose_probe.gd"
fi
sed -i 's@src/main.gd@src/pose_probe.gd@; /save_records/d' "$d/src/main.tscn"
godot --headless --path "$d" --check-only -s src/pose_probe.gd
godot --headless --path "$d" --export-pack Web "$out/web/index.pck" >"$out/export.log" 2>&1
