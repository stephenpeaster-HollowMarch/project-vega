#!/usr/bin/env bash
# Prepare one probe. Both switches are supplied by the local test browser.
set -euo pipefail
d=$1
out=$2
mkdir "$out"
git archive 4dbc273 tools/wave-pack | tar -x -C "$out"
OPENING_COST=1 bash tools/music-ready/boundary.sh "$d" "$out" retain
