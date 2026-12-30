#!/usr/bin/env bash
set -euo pipefail
d=$(mktemp -d "$PWD/build/turns.XXXXXX")
echo "$d"
mkdir -p "$d/stage" "$d/build/web" "$d/src"
touch "$d/build/.gdignore"
git archive c0fc58d project.godot export_presets.cfg src/main.tscn | tar -x -C "$d"
git archive c0fc58d:tools/bridge3d turns.png vega_start.png nyx_start.png | tar -x -C "$d/stage"
cp tools/sheet-upload/probe.gd.inc "$d/src/main.gd"
cp tools/sheet-upload/quarters.gd.inc "$d/build/quarters.gd"
sed -i '/save_records = true/d' "$d/src/main.tscn"
engine=(godot --headless --path "$d")
"${engine[@]}" -s build/quarters.gd
for file in "$d"/stage/q?.png; do
 printf "[remap]\nimporter=\"texture\"\n[params]\nprocess/fix_alpha_border=false\n" >"$file.import"
done
"${engine[@]}" --import >"$d/build/import.log" 2>&1
"${engine[@]}" -s build/quarters.gd -- verify
"${engine[@]}" --export-release Web >"$d/build/export.log" 2>&1
if grep -E 'SCRIPT ERROR|^ERROR' "$d"/build/*.log; then exit 1; fi
node tools/sheet-upload/run.cjs "$d/build/web" turns | tee "$d/build/results.jsonl"
