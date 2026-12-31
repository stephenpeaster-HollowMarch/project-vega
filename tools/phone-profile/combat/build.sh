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
test ! -e "$d/stage/probe_bridge.gd"
test ! -e "$d/stage/probe_bridge.gd.uid"
cp "$d/src/main.tscn" "$out/main.orig"
cp "$d/stage/sword.gd" "$out/sword.orig"
trap 'cp "$out/sword.orig" "$d/stage/sword.gd"; cp "$out/main.orig" "$d/src/main.tscn"; rm -f "$d/stage/probe_bridge.gd" "$d/stage/probe_bridge.gd.uid" "$d/src/pose_probe.gd" "$d/src/pose_probe.gd.uid"' EXIT
if [[ ${2:-poses} == films ]]; then
  sed '/^ JavaScriptBridge.eval("window.beginCombat()")/,$d' tools/phone-profile/combat/probe.gd.inc >"$d/src/pose_probe.gd"
  cat tools/phone-profile/combat/films.gd.inc >>"$d/src/pose_probe.gd"
  sed -i '/^func choose(b)/i var probe_key:=""
/^func choose(b)/a\ if probe_key!="": return [probe_key,-1.0]' "$d/stage/sword.gd"
elif [[ ${2:-poses} == effects ]]; then
  sed '/^ for wave in 3:/,$d' tools/phone-profile/combat/probe.gd.inc >"$d/src/pose_probe.gd"
  cat tools/phone-profile/combat/effects.gd.inc >>"$d/src/pose_probe.gd"
elif [[ ${2:-poses} == growth ]]; then
  sed 's/1024 if slot==0/int(JavaScriptBridge.eval("window.capacity")) if slot==0/' "$d/stage/bridge.gd" >"$d/stage/probe_bridge.gd"
  cp tools/phone-profile/specials/growth.gd.inc "$d/src/pose_probe.gd"
elif [[ ${2:-poses} == vega ]]; then
  sed '/^func sync(b:Battle/i var surge_us:=0\nvar swarm_us:=0\nvar allies_us:=0
/^ if power: power.sync/i\ var probe_start=Time.get_ticks_usec()
/^ if power: power.sync/a\ surge_us=Time.get_ticks_usec()-probe_start
/^ sync_swarm(b)/i\ probe_start=Time.get_ticks_usec()
/^ sync_swarm(b)/a\ swarm_us=Time.get_ticks_usec()-probe_start
/^ sync_allies(b,formation,t)/i\ probe_start=Time.get_ticks_usec()
/^ sync_allies(b,formation,t)/a\ allies_us=Time.get_ticks_usec()-probe_start' "$d/stage/bridge.gd" >"$d/stage/probe_bridge.gd"
  cat tools/phone-profile/specials/vega.gd.inc >"$d/src/pose_probe.gd"
  sed -n '/^func setup(/,/^func trial(/{ /^func trial(/!p; }' tools/phone-profile/specials/nyx.gd.inc | sed 's/Hero.NYX/Hero.VEGA/' >>"$d/src/pose_probe.gd"
elif [[ ${2:-poses} == nyx || ${2:-poses} == buffers ]]; then
  probe=web
  if [[ $2 == buffers ]]; then probe=buffers; fi
  cat "tools/phone-profile/specials/$probe.gd.inc" >"$d/src/pose_probe.gd"
  sed -n '/^func setup(/,/^func trial(/{ /^func trial(/!p; }' tools/phone-profile/specials/nyx.gd.inc >>"$d/src/pose_probe.gd"
else
  cp tools/phone-profile/combat/probe.gd.inc "$d/src/pose_probe.gd"
fi
sed -i 's@src/main.gd@src/pose_probe.gd@; /save_records/d' "$d/src/main.tscn"
godot --headless --path "$d" --check-only -s src/pose_probe.gd
godot --headless --path "$d" --export-pack Web "$out/web/index.pck" >"$out/export.log" 2>&1
