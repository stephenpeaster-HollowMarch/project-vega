#!/usr/bin/env bash
# Never replace the playable build. Each pilot uses a fresh browser.
set -eu
cd "$(dirname "$0")/../.."
mkdir -p build
d=$(bash tools/bridge3d/prepare.sh)
echo "$d" >&2
godot --headless --path "$d" --import >"$d/import.log" 2>&1
cp tools/bridge3d/opening_web.gd "$d/stage/"
python3 tools/bridge3d/opening_sections.py "$d"
sed -i 's@res://src/main.gd@res://stage/opening_web.gd@' "$d/src/main.tscn"
godot --headless --path "$d" --check-only -s stage/opening_web.gd
godot --headless --path "$d" --export-release Web >"$d/export.log" 2>&1
for pilot in 0 1; do
  timeout 300 node tools/bridge3d/overdrive.cjs "$d/build/web" opening "$pilot" >"$d/open-$pilot.json"
done
python3 tools/bridge3d/opening_report.py "$d"/open-{0,1}.json
