#!/usr/bin/env bash
set -eu
d=$(realpath "$1")
[[ "$d" == "$PWD"/build/bridge.* && -f "$d/stage/troops.png" ]] || exit 2
for file in before_payout after_payout payout_test; do test ! -e "$d/src/$file.gd"; done
trap 'for file in before_payout after_payout payout_test; do unlink "$d/src/$file.gd"; done' EXIT
git show 7fefb70:src/jackpot.gd >"$d/src/before_payout.gd"
cp src/jackpot.gd "$d/src/after_payout.gd"
cp tools/activation-cost/parity.gd "$d/src/payout_test.gd"
godot --headless --path "$d" -s src/payout_test.gd
