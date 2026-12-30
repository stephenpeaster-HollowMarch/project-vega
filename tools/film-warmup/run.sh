#!/usr/bin/env bash
set -euo pipefail
root=$1
d=$(tail -1 "$root/path")
[[ "$d" == "$PWD"/build/combat.??????/build/bridge.?????? ]] || exit 2
sed '/^ var keys:Array/,$d' tools/combat-films/probe.gd.inc >"$d/src/probe.gd"
cat tools/film-warmup/entry.gd.inc >>"$d/src/probe.gd"
sed -i 's|res://src/main.gd|res://src/probe.gd|; /save_records = true/d' "$d/src/main.tscn"
sed -e '/^var last_shot/i var probe_rounds:=0' -e '/^ embers.fire(from,to/i\ if not lead: probe_rounds+=1' "$root/src/gunfire.gd" >"$d/src/gunfire.gd"
cmp "$root/tools/bridge3d/sword.gd" "$d/stage/sword.gd"
godot --headless --path "$d" --check-only -s src/probe.gd
godot --headless --path "$d" --export-release Web >"$root/export.log" 2>&1
if grep -E 'SCRIPT ERROR|^ERROR' "$root/export.log"; then exit 1; fi
node tools/sheet-upload/run.cjs "$d/build/web" film-warm | tee "$root/warm.jsonl"
