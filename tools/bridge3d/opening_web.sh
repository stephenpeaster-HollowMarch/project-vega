#!/usr/bin/env bash
# Never replace the playable build. Each pilot uses a fresh browser.
set -eu
cd "$(dirname "$0")/../.."
extra=()
case "${1:-}" in
  "") runs=(default0 default1) ;;
  --audio) runs=(default0 register0 register1 default1) ;;
  --stream) runs=(stream0 default0 default1 stream1); extra=(worklet) ;;
  *) echo "usage: $0 [--audio|--stream]" >&2; exit 2 ;;
esac
mkdir -p build
d=$(bash tools/bridge3d/prepare.sh)
echo "$d" >&2
godot --headless --path "$d" --import >"$d/import.log" 2>&1
cp tools/bridge3d/opening_web.gd "$d/stage/"
python3 tools/bridge3d/opening_sections.py "$d"
sed -i 's@res://src/main.gd@res://stage/opening_web.gd@' "$d/src/main.tscn"
godot --headless --path "$d" --check-only -s stage/opening_web.gd
godot --headless --path "$d" --export-release Web >"$d/export.log" 2>&1
reports=()
for pair in "${runs[@]}"; do
  report="$d/open-${pair#default}.json"
  timeout 300 node tools/bridge3d/overdrive.cjs "$d/build/web" opening "${pair: -1}" "${pair%?}" "${extra[@]}" >"$report"
  reports+=("$report")
done
python3 tools/bridge3d/opening_report.py ${1:+"$1"} "${reports[@]}"
