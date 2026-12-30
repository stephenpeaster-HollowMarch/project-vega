#!/usr/bin/env bash
set -euo pipefail
d=$(realpath "$1")
[[ "$d" == */build/bridge.?????? && -f "$d/stage/sword_sweep.ogv" ]] || exit 2
backup=$(mktemp -d "$d/build/start.XXXXXX")
cp "$d/src/main.gd" "$d/stage/bridge.gd" "$d/src/sound.gd" "$backup/"
trap 'cp "$backup/main.gd" "$backup/sound.gd" "$d/src/"; cp "$backup/bridge.gd" "$d/stage/"' EXIT
python3 tools/control-cost/instrument.py "$d"
if [[ ${TRACE_RUN:-0} == 1 ]]; then
  test ! -e "$d/src/pilot.gd"
  cp tools/control-cost/pilot.gd "$d/src/pilot.gd"
  trap 'cp "$backup/main.gd" "$backup/sound.gd" "$d/src/"; cp "$backup/bridge.gd" "$d/stage/"; unlink "$d/src/pilot.gd"' EXIT
  python3 tools/control-cost/trace.py "$d"
  if [[ ${MUSIC_RUN:-0} == 1 ]]; then python3 tools/music-ready/probe.py "$d"; fi
fi
if [[ -n ${COMBINED_TOOLS:-} ]]; then
  git diff f7e9f11^ f7e9f11 -- tools/bridge3d/bridge.gd | patch --batch --forward "$d/stage/bridge.gd"
  python3 "$COMBINED_TOOLS/patch.py" "$d"
  if [[ ${SPLIT_GATE:-0} == 1 ]]; then python3 tools/music-ready/boundary.py "$d"; fi
  if [[ ${SPLIT_GATE:-0} == retain ]]; then python3 tools/music-ready/boundary.py "$d" --retain; fi
fi
# Refresh the entry scene after any previous temporary probe export.
touch "$d/src/main.tscn"
godot --headless --path "$d" --export-release Web >"$d/start-export.log" 2>&1
if grep -E '^ERROR|SCRIPT ERROR' "$d/start-export.log"; then exit 1; fi
for asset in "$d"/build/web/index.{pck,wasm,js}; do
 gzip -6nc "$asset" >"$asset.gz"
 wc -c "$asset" "$asset.gz"
done
python3 tools/control-cost/shell.py "$d/build/web/index.html"
