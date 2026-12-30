#!/usr/bin/env bash
# Run from the diagnostic branch with a prepared disposable stage.
set -euo pipefail
d=$(realpath "$1")
web="$d/build/web"
logs=$2
mkdir "$logs"
export CHROMIUM=${CHROMIUM:-/usr/bin/chromium} TRACE_RUN=1 AUDIO_PROBE=observe CPU_RATE=1 LOCAL_ONLY=1
unset MEMORY_RUN
for label in channels peak; do
  unset CHECK_CHANNELS MUSIC_PSS
  if [[ "$label" == channels ]]; then export CHECK_CHANNELS=1; else export MUSIC_PSS=1; fi
  MUSIC_RUN=1 bash tools/control-cost/export.sh "$d"
  for mode in paced ready stock; do
    if [[ "$mode" != stock ]]; then
      js=$(mktemp -d "$d/build/copy.XXXXXX")/loader.js
      args=()
      if [[ "$mode" == paced ]]; then args+=(--paced); fi
      python3 tools/music-ready/loader.py "$web/index.js" "$js" "${args[@]}"
      gzip -6nc "$js" >"$web/index.ready.js.gz"
    fi
    MUSIC_RUN=${mode/paced/ready} node tools/control-cost/run.cjs "$web" \
      >"$logs/$label-$mode.jsonl" 2>"$logs/$label-$mode.log"
  done
done
python3 tools/music-ready/compare.py "$logs"
