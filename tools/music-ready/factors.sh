#!/usr/bin/env bash
set -euo pipefail
export CHROMIUM=${CHROMIUM:-/usr/bin/chromium} CPU_RATE=1
unset LOCAL_ONLY
for sequence in 1 2; do
  modes=(none audio both pack)
  if [[ $sequence == 2 ]]; then modes=(pack both audio none); fi
  mkdir -p "$2/$sequence"
  for mode in "${modes[@]}"; do
    prefix="$2/$sequence/$mode"
    if [[ -f "$prefix.log" ]] && grep -q '^BBRESULT ' "$prefix.log"; then continue; fi
    echo "$prefix"
    node build/factors.cjs "$1/retained" "$mode" >"$prefix.jsonl" 2>"$prefix.log" || {
      tail -10 "$prefix.log" | cut -c1-160
      exit 1
    }
  done
done
