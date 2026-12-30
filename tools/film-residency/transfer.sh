#!/usr/bin/env bash
# Input is a disposable film stage after blocks.py, before re-export.
set -euo pipefail
d=$(realpath "$1")
out=$2
grep -q '^func block_page' "$d/src/check.gd"
mkdir "$out"
for mode in stock blocks; do
  dest="$out/$mode"
  cp -a "$d" "$dest"
  if [[ $mode == stock ]]; then
    mv "$dest"/stage/{play,scene}.bin "$out/"
  else
    mv "$dest"/stage/vega_{play,scene}.png{,.import} "$out/"
  fi
  godot --headless --path "$dest" --export-release Web >"$dest/export.log" 2>&1
  if grep -E '^ERROR|SCRIPT ERROR' "$dest/export.log"; then exit 1; fi
  for asset in "$dest"/build/web/index.{pck,wasm,js}; do
    gzip -6nc "$asset" >"$asset.gz"
    wc -c "$asset" "$asset.gz"
  done
done
