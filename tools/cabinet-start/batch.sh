#!/usr/bin/env bash
# Pass the temporary project directory printed by split.sh. No game files change.
set -eu
cd "$(dirname "$0")/../.."
d=${1:?expected a disposable split.sh project}
test -f "$d/stage/split.gd"
test -f "$d/build/web/index.pck"
probe=tools/cabinet-start
logs=$(mktemp -d "$d/build/batches.XXXXXX")
echo "$logs"
export CPU_RATE=1 CHROMIUM=${CHROMIUM:-/usr/bin/chromium}
unset PROFILE_GL DISCOVER BATCH_SIZE BATCH_LIST
node "$probe/check_batch.cjs"
DISCOVER="$logs/list.json" timeout 180 node "$probe/run.cjs" "$d/build/web" 1 normal >"$logs/discover.log"
export BATCH_LIST="$logs/list.json"
for pair in 0a 12a 12b 0b 64a 0c 0d 64b; do
  BATCH_SIZE=${pair%?} timeout 180 node "$probe/run.cjs" "$d/build/web" 1 normal >"$logs/$pair.log"
done
python3 -B "$probe/batch_report.py" "$BATCH_LIST" "$logs/discover.log" "$logs"/{0a,12a,12b,0b,64a,0c,0d,64b}.log
