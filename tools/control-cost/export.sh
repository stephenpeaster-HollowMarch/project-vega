#!/usr/bin/env bash
set -euo pipefail
d=$(realpath "$1")
[[ "$d" == */build/bridge.?????? && -f "$d/stage/sword_sweep.ogv" ]] || exit 2
backup=$(mktemp -d "$d/build/start.XXXXXX")
cp "$d/src/main.gd" "$d/stage/bridge.gd" "$backup/"
trap 'cp "$backup/main.gd" "$d/src/"; cp "$backup/bridge.gd" "$d/stage/"' EXIT
python3 tools/control-cost/instrument.py "$d"
# Refresh the entry scene after any previous temporary probe export.
touch "$d/src/main.tscn"
godot --headless --path "$d" --export-release Web >"$d/start-export.log" 2>&1
if grep -E '^ERROR|SCRIPT ERROR' "$d/start-export.log"; then exit 1; fi
for asset in "$d"/build/web/index.{pck,wasm,js}; do
 gzip -6nc "$asset" >"$asset.gz"
 wc -c "$asset" "$asset.gz"
done
python3 tools/control-cost/shell.py "$d/build/web/index.html"
