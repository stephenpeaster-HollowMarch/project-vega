#!/usr/bin/env bash
# Disposable stage only. Never replace the playable preview.
set -eu
cd "$(dirname "$0")/../.."
mkdir -p build
d=$(bash tools/bridge3d/prepare.sh)
cp tools/bridge3d/{sustained,overdrive}.gd "$d/stage/"
case ${1:-hits} in
  crowd|msaa|trim) sed -i "s/const MODE:=\"hits\"/const MODE:=\"$1\"/" "$d/stage/overdrive.gd" ;;
  nyx) cp tools/bridge3d/nyx_road.gd "$d/stage/overdrive.gd" ;;
  entrance|queen)
    cp tools/bridge3d/entrance.gd "$d/stage/overdrive.gd"
    if [[ $1 == queen ]]; then sed -i 's/const QUEEN:=false/const QUEEN:=true/' "$d/stage/overdrive.gd"; fi ;;
  hits) ;;
  *) echo "Expected hits, crowd, msaa, trim, nyx, entrance or queen" >&2; exit 2 ;;
esac
sed -i 's@res://src/main.gd@res://stage/overdrive.gd@;s/save_records = true/save_records = false/' "$d/src/main.tscn"
godot --headless --path "$d" --import >"$d/import.log" 2>&1
godot --headless --path "$d" --export-release Web >"$d/export.log" 2>&1
echo "$d" >&2
timeout 360 node tools/bridge3d/overdrive.cjs "$d/build/web" "${1:-hits}"
