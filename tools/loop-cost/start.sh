#!/usr/bin/env bash
set -eu
web=$(realpath "$1")
out=$(realpath "$2")
python3 start.py "$web/index.js" "$out"
export CPU_RATE=1 MODE=stock
unset CHECK_PCM
for k in stock1 reuse1 direct1 direct2 reuse2 stock2; do
  TEST_LOADER="$out/${k%?}.js" node run.cjs "$web" >"$out/$k.log"
done
for mode in stock direct; do
  CHECK_PCM=1 TEST_LOADER="$out/$mode.js" node run.cjs "$web" >"$out/$mode-check.log"
  grep '^CPU PCM ' "$out/$mode-check.log" >"$out/$mode.txt"
done
cmp "$out/stock.txt" "$out/direct.txt"
