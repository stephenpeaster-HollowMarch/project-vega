#!/usr/bin/env bash
set -euo pipefail
export CHROMIUM=${CHROMIUM:-/usr/bin/chromium} CPU_RATE=1
mkdir -p "$2"
for label in main1 worker1 worker2 main2; do
  prefix="$2/$label"
  if [[ -f "$prefix.log" ]] && grep -q '^BBRESULT ' "$prefix.log"; then continue; fi
  echo "$label"
  node build/compare-worker.cjs "$1" both "${label%[12]}" >"$prefix.jsonl" 2>"$prefix.log" || {
    tail -10 "$prefix.log"|cut -c1-165
    exit 1
  }
done
