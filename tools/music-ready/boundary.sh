#!/usr/bin/env bash
# Reuse the original combined benchmark's archived wave tools.
set -euo pipefail
d=$(realpath "$1")
out=$(realpath "$2")
tools="$out/tools/wave-pack"
web="$d/build/web"
test -f "$tools/patch.py"
label=staggered
if [[ ${3:-1} == retain ]]; then label=retained; fi
test ! -e "$out/$label"
unset CHECK_CHANNELS MEMORY_RUN
TRACE_RUN=1 MUSIC_RUN=1 FULL_CAMPAIGN=1 SPLIT_GATE=${3:-1} COMBINED_TOOLS="$tools" \
  bash tools/control-cost/export.sh "$d"
python3 "$tools/pack.py" "$web" "$out/$label"
python3 tools/music-ready/loader.py "$web/index.js" "$out/$label-loader.js" --paced
gzip -6nc "$out/$label-loader.js" >"$out/$label/index.js.gz"
