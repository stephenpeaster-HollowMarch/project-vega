#!/usr/bin/env bash
set -euo pipefail
mkdir -p build
d=$(mktemp -d "$PWD/build/trim.XXXXXX")
echo "$d"
mkdir -p "$d/stage" "$d/build/web"
touch "$d/build/.gdignore"
git archive 73a2cdf project.godot export_presets.cfg src/main.tscn | tar -x -C "$d"
sed -i '/save_records = true/d' "$d/src/main.tscn"
cp tools/sheet-upload/probe.gd.inc "$d/src/main.gd"
for hero in vega nyx; do
 for version in old new; do
  ref=73a2cdf
  if [[ $version == old ]]; then ref=73a2cdf^; fi
  git show "$ref:tools/bridge3d/${hero}_scene.png" >"$d/stage/${hero}_$version.png"
  git show "$ref:tools/bridge3d/${hero}_film.json" >"$d/stage/${hero}_$version.json"
 done
done
godot --headless --path "$d" --import >"$d/build/import.log" 2>&1
godot --headless --path "$d" --export-release Web >"$d/build/export.log" 2>&1
if grep -E 'SCRIPT ERROR|^ERROR' "$d"/build/*.log; then exit 1; fi
node tools/sheet-upload/run.cjs "$d/build/web" trim | tee "$d/build/results.jsonl"
