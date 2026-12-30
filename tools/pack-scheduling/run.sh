#!/usr/bin/env bash
set -eu
export CPU_RATE=1 CHROMIUM=${CHROMIUM:-/usr/bin/chromium}
unset LOCAL_ONLY
mkdir -p "$2"
for trial in delay1 slice1 slice2 delay2; do
  prefix=$2/$trial
  if grep -qs '^BBRESULT ' "$prefix.log"; then continue; fi
  echo "$trial"
  node build/schedule.cjs "$1" "${trial%?}" >"$prefix.jsonl" 2>"$prefix.log"
done
