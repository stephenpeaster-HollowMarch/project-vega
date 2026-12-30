#!/usr/bin/env bash
# Reuse the existing renderer RSS sampler in separate processes for each boss.
set -eu
d=$(realpath "$1")
bash tools/boss-memory/stage.sh "$d"
for trial in split1 batch1 batch2 split2; do
  RSS=1 CPU_RATE=1 node tools/army-load/run.cjs "$d/build/web" "${trial%?}" >"build/boss-$trial.log"
done
python3 tools/boss-memory/analyze.py build/boss-{split,batch}{1,2}.log
