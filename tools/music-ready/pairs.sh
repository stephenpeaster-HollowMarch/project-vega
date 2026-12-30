#!/usr/bin/env bash
# Reuse exports and runner prepared per BOUNDARY.md, without changing them.
set -euo pipefail
export CPU_RATE=1 CHROMIUM=${CHROMIUM:-/usr/bin/chromium}
unset LOCAL_ONLY
out=$1
logs=$2
for pair in 1 2 3; do
  mkdir -p "$logs/$pair"
  order=(retained stock)
  if [[ $pair == 2 ]]; then order=(stock retained); fi
  for name in "${order[@]}"; do
    prefix=$logs/$pair/$name
    if [[ -f "$prefix.log" ]] && grep -q '^BBRESULT ' "$prefix.log"; then continue; fi
    mode=combined
    if [[ $name == stock ]]; then mode=stock; fi
    echo "$pair $name"
    node build/profile.cjs "$out/$name" "$mode" >"$prefix.jsonl" 2>"$prefix.log"
  done
done
