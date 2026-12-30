#!/usr/bin/env bash
# Create an isolated retained-sheet campaign using only the baked Queen geometry.
set -euo pipefail
d=$1
out=$2
mkdir "$out"
dest=$(mktemp -d "$d/build/bridge.XXXXXX")
# stage.sh creates its destination. Use a fresh nested build directory.
mkdir "$dest/build"
trial="$dest/build/bridge.sample"
bash tools/queen-cache/stage.sh "$d" "$trial"
python3 tools/queen-cache/probe.py "$trial" --campaign
git archive 4dbc273 tools/wave-pack | tar -x -C "$out"
python3 tools/queen-cache/partition.py "$out/tools/wave-pack/pack.py"
bash tools/music-ready/boundary.sh "$trial" "$out" retain
