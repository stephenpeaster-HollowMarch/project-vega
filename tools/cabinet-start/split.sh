#!/usr/bin/env bash
# Keep all timing exports isolated from the playable game.
set -eu
cd "$(dirname "$0")/../.."
d=$(bash tools/bridge3d/prepare.sh)
echo "$d"
probe=tools/cabinet-start
cp "$probe/split.gd" "$d/stage/"
sed -i 's@res://src/main.gd@res://stage/split.gd@' "$d/src/main.tscn"
godot --headless --path "$d" --import >"$d/import.log" 2>&1
godot --headless --path "$d" --export-release Web >"$d/export.log" 2>&1
export CPU_RATE=1 CHROMIUM=${CHROMIUM:-/usr/bin/chromium}
unset PROFILE_GL
for pair in normal1 split1 split2 normal2; do
  timeout 180 node "$probe/run.cjs" "$d/build/web" 1 "${pair%?}" >"$d/$pair.log"
done
python3 "$probe/split_report.py" "$d"/{normal1,split1,split2,normal2}.log
for mode in normal split; do
  PROFILE_GL=1 timeout 180 node "$probe/run.cjs" "$d/build/web" 1 "$mode" >"$d/gl-$mode.log"
done
python3 -B "$probe/gl_report.py" "$d"/gl-{normal,split}.log
