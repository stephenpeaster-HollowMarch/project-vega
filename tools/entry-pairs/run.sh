#!/usr/bin/env bash
# Switch only the browser loader on the two existing Web exports.
set -euo pipefail
export CPU_RATE=1 CHROMIUM=${CHROMIUM:-/usr/bin/chromium}
unset LOCAL_ONLY
base=$(realpath "$1")
mkdir -p "$2"
out=$(realpath "$2")
cmp "$base/stock/index.wasm.gz" "$base/retained/index.wasm.gz"
for factor in audio pack; do
  data=stock; loader=retained
  if [[ $factor == pack ]]; then data=retained; loader=stock; fi
  dir="$out/$factor"
  if [[ ! -d $dir ]]; then
    mkdir "$dir"
    for file in "$base/$data"/index.*; do
      if [[ ${file##*/} != index.js.gz ]]; then ln -s "$file" "$dir/"; fi
    done
    ln -s "$base/$loader/index.js.gz" "$dir/"
  fi
  test "$dir/index.js.gz" -ef "$base/$loader/index.js.gz"
  test "$dir/index.pck.gz" -ef "$base/$data/index.pck.gz"
done
for pair in 1 2 3; do
  mkdir -p "$out/$pair"
  order=(audio pack)
  if [[ $pair == 2 ]]; then order=(pack audio); fi
  for factor in "${order[@]}"; do
    prefix="$out/$pair/$factor"
    if grep -qs '^BBRESULT ' "$prefix.log"; then continue; fi
    mode=stock
    if [[ $factor == pack ]]; then mode=combined; fi
    echo "$pair $factor"
    node build/profile.cjs "$out/$factor" "$mode" >"$prefix.jsonl" 2>"$prefix.log"
  done
done
