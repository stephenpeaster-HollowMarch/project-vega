#!/usr/bin/env bash
set -euo pipefail
d=$(realpath "$1")
out=$2
mkdir "$out"
# The existing startup profiler restores the temporary main and bridge sources on exit.
export TRACE_RUN=1
unset MEMORY_RUN SPLIT_PROBE
bash tools/control-cost/export.sh "$d"
cp -r "$d/build/web" "$out/stock"
sed '/^# Refresh the entry scene/i python3 tools/wave-pack/patch.py "$d"' tools/control-cost/export.sh | bash -s -- "$d"
python3 tools/wave-pack/pack.py "$d/build/web" "$out/split"
