#!/usr/bin/env bash
# Run only on a disposable, prepared bridge stage.
set -euo pipefail
d=$(realpath "$1")
out=$(realpath -m "$2")
mkdir "$out"
export TRACE_RUN=1 MUSIC_RUN=1 FULL_CAMPAIGN=1
unset CHECK_CHANNELS MEMORY_RUN COMBINED_TOOLS
git archive 4dbc273 tools/wave-pack | tar -x -C "$out"
tools="$out/tools/wave-pack"
web="$d/build/web"
bash tools/control-cost/export.sh "$d"
cp -r "$web" "$out/stock"
COMBINED_TOOLS="$tools" bash tools/control-cost/export.sh "$d"
python3 "$tools/pack.py" "$web" "$out/combined"
python3 tools/music-ready/loader.py "$web/index.js" "$out/loader.js" --paced
gzip -6nc "$out/loader.js" >"$out/combined/index.js.gz"
