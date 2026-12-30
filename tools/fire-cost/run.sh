#!/usr/bin/env bash
set -euo pipefail
root=$1
d=$(tail -1 "$root/path")
[[ "$d" == "$PWD"/build/combat.??????/build/bridge.?????? ]] || exit 2
cp tools/fire-cost/probe.gd.inc "$d/src/probe.gd"
sed -i 's|res://src/main.gd|res://src/probe.gd|; /save_records = true/d' "$d/src/main.tscn"
cp "$root/src/gunfire.gd" "$d/src/"
cp "$root/tools/bridge3d/sword.gd" "$d/stage/"
sed '/^var blasting/i var probe_count:=0
/^ blasting=3$/a\ probe_count+=1' "$root/tools/bridge3d/siege.gd" >"$d/stage/siege.gd"
godot --headless --path "$d" --check-only -s src/probe.gd
godot --headless --path "$d" --export-release Web >"$root/fire.log" 2>&1
if grep -E 'SCRIPT ERROR|^ERROR' "$root/fire.log"; then exit 1; fi
node tools/depth-cost/run.cjs "$d/build/web" | tee "$root/fire.jsonl"
