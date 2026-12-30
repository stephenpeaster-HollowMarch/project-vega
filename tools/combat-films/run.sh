#!/usr/bin/env bash
set -euo pipefail
root=$1
d=$(tail -1 "$root/path")
[[ "$d" == "$PWD"/build/combat.??????/build/bridge.?????? ]] || exit 2
cp tools/combat-films/probe.gd.inc "$d/src/probe.gd"
sed -i 's|res://src/main.gd|res://src/probe.gd|; /save_records = true/d' "$d/src/main.tscn"
sed -e '/^func show(/i var probe_key:="wait"' -e 's/var pick:=choose(b)/var pick:Array=[probe_key,-1.0]/' "$root/tools/bridge3d/sword.gd" >"$d/stage/sword.gd"
sed -e '/^var last_shot/i var probe_rounds:=0' -e '/^ embers.fire(from,to/i\ if not lead: probe_rounds+=1' "$root/src/gunfire.gd" >"$d/src/gunfire.gd"
godot --headless --path "$d" --export-release Web >"$root/export.log" 2>&1
if grep -E 'SCRIPT ERROR|^ERROR' "$root/export.log"; then exit 1; fi
node tools/sheet-upload/run.cjs "$d/build/web" films | tee "$root/results.jsonl"
