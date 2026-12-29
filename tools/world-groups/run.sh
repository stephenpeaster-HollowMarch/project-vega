#!/usr/bin/env bash
# Only stage and measure disposable exports.
set -eu
cd "$(dirname "$0")/../.."
d=$(bash tools/bridge3d/prepare.sh)
echo "$d"
probe=tools/world-groups
cp "$probe/check.gd" "$d/stage/"
sed -i 's@res://src/main.gd@res://stage/check.gd@' "$d/src/main.tscn"
godot --headless --path "$d" --import >"$d/import.log" 2>&1
godot --headless --path "$d" --export-release Web >"$d/export.log" 2>&1
export CPU_RATE=1 CHROMIUM=${CHROMIUM:-/usr/bin/chromium}
for variant in groups front; do
  logs=()
  for pair in "${variant}1" normal1 normal2 "${variant}2" "${variant}P" normalP; do
    log="$d/$variant-$pair.log"
    check=time
    if [[ $pair == *P ]]; then check=pixels; fi
    timeout 180 node "$probe/run.cjs" "$d/build/web" 1 "${pair%?}" "$check" >"$log"
    logs+=("$log")
  done
  opts=()
  if [[ $variant == front ]]; then opts=(--front); fi
  python3 -B "$probe/report.py" "${opts[@]}" "${logs[@]}"
done
