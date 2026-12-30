#!/usr/bin/env bash
# Supply an exported diagnostic Web folder and the optional local Direct loader.
set -eu
web=$(realpath "$1")
direct=$(realpath "$2")
test "$(sha256sum "$web/index.js" | cut -d' ' -f1)" = 33c94cb3175f3333b82e2a3be5e8e86f77986f0aa2042b1631f6367a4e5bb6ba
test "$(sha256sum "$direct" | cut -d' ' -f1)" = eb5d9598ceec7f77154ace971d0286694e84695bccb79927dd8ab242d67af8d6
out=$(mktemp -d build/audio-route.XXXXXX)
echo "$out"
order=(stock1 direct1 direct2 stock2)
if [[ ${REVERSE:-0} == 1 ]]; then order=(direct1 stock1 stock2 direct2); fi
for trial in "${order[@]}"; do
  unset TEST_LOADER
  if [[ $trial == direct* ]]; then export TEST_LOADER="$direct"; fi
  node tools/audio-route/run.cjs "$web" >"$out/$trial.log"
done
python3 tools/audio-route/report.py "$out"
