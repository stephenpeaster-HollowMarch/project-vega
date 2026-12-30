#!/usr/bin/env bash
set -euo pipefail
d=$(mktemp -d "$PWD/build/late.XXXXXX")
echo "$d"
mkdir -p "$d/build/web"
touch "$d/build/.gdignore"
cp -r "$1"/{project.godot,export_presets.cfg,src,stage} "$d/"
git archive c0fc58d assets/audio/h_train.ogg assets/audio/warning.ogg | tar -x -C "$d"
python3 tools/train-cost/late.py "$d/src/main.gd"
godot --headless --path "$d" --import >"$d/build/import.log" 2>&1
godot --headless --path "$d" --export-release Web >"$d/build/export.log" 2>&1
if grep -E 'SCRIPT ERROR|^ERROR' "$d"/build/*.log; then exit 1; fi
git show 4dbc273:tools/wave-pack/pack.py | sed '/^def classify/,$d' >"$d/build/pack_io.py"
PYTHONPATH="$d/build" python3 tools/train-cost/split.py "$d/build/web"
node tools/sheet-upload/run.cjs "$d/build/web" train-pack | tee "$d/build/results.jsonl"
