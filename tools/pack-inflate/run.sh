#!/usr/bin/env bash
set -eu
export CPU_RATE=1 CHROMIUM=${CHROMIUM:-/usr/bin/chromium}
unset LOCAL_ONLY BLOCK_WORKER
python3 tools/pack-inflate/prepare.py
node build/inflate/recovery.cjs "$1"
BLOCK_WORKER=1 node build/inflate/recovery.cjs "$1"
mkdir -p "$2"
for variant in inflate delay; do
  echo "$variant"
  node build/inflate.cjs "$1" "$variant" >"$2/$variant.jsonl" 2>"$2/$variant.log"
done
