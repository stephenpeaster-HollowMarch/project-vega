#!/usr/bin/env bash
set -euo pipefail
export CHROMIUM=${CHROMIUM:-/usr/bin/chromium} CPU_RATE=1
unset LOCAL_ONLY
mkdir -p "$2"
python3 tools/pack-scheduling/prepare.py "$1"
sed -e 's/stage(i){/stage(i,early=false){/' \
    -e 's/|| !status.waiting) return false/|| (!status.waiting \&\& !early)) return false/' \
    -e 's/if(!prepared \&\& !busy) download(i)/if(!prepared \&\& !busy \&\& staged!==i) download(i)/' \
    -e 's/const start=performance.now()/staged=i;const start=performance.now()/' \
    -e 's/let active=false, current=0/let staged=0, active=false, current=0/' \
    build/delay.html >build/warm.html
cp build/warm.html build/cold.html
sed -e "s/'delay','slice'/'warm','cold'/" \
    -e "/const page=await browser.newPage/a\    if(variant==='warm') await page.addInitScript(()=>{window.earlyHive=true})" \
    build/schedule.cjs >build/hive.cjs
for label in warm1 cold1 cold2 warm2; do
  prefix=$2/$label
  if grep -qs '^BBRESULT ' "$prefix.log"; then continue; fi
  echo "$label"
  node build/hive.cjs "$1" "${label%?}" >"$prefix.jsonl" 2>"$prefix.log"
done
