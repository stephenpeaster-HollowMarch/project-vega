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
  if [[ ${ZSTD_PAGES:-0} == 1 ]]; then
    # Keep the loader identical in both test packs. Only blocks uses it.
    if [[ $mode == blocks ]]; then
      for page in "$dest"/stage/{play,scene}.bin; do
        zstd -q -12 -c "$page" >"$page.zst"
        zstd -qdc "$page.zst" | cmp - "$page"
        mv "$page.zst" "$page"
      done
    fi
    grep -q '^ var data:=FileAccess.get_file_as_bytes' "$dest/src/check.gd"
    sed -i '/^ var data:=FileAccess.get_file_as_bytes/a\ data=data.decompress(8141344 if h==2980 else 8665504,FileAccess.COMPRESSION_ZSTD)' "$dest/src/check.gd"
  fi
  godot --headless --path "$dest" --export-release Web >"$dest/export.log" 2>&1
  if grep -E '^ERROR|SCRIPT ERROR' "$dest/export.log"; then exit 1; fi
  for asset in "$dest"/build/web/index.{pck,wasm,js}; do
    gzip -6nc "$asset" >"$asset.gz"
    wc -c "$asset" "$asset.gz"
  done
done
