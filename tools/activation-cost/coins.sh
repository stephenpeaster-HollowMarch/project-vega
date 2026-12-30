#!/usr/bin/env bash
set -eu
d=$(realpath "$1")
[[ "$d" == "$PWD"/build/bridge.* && -f "$d/assets/arcade/gold.png" ]] || exit 2
test ! -e "$d/src/payout_test.gd"
cmp src/main.tscn "$d/src/main.tscn"
test ! -e "$d/src/before_payout.gd"
test ! -e "$d/src/after_payout.gd"
trap 'cp src/main.tscn "$d/src/main.tscn"; unlink "$d/src/payout_test.gd"; unlink "$d/src/before_payout.gd"; unlink "$d/src/after_payout.gd"' EXIT
git show 7fefb70:src/jackpot.gd >"$d/src/before_payout.gd"
cp src/jackpot.gd "$d/src/after_payout.gd"
cp tools/activation-cost/coins.gd "$d/src/payout_test.gd"
sed 's@src/main.gd@src/payout_test.gd@' src/main.tscn >"$d/src/main.tscn"
godot --headless --path "$d" --export-release Web >"$d/coins-export.log" 2>&1
if grep -E '^ERROR|SCRIPT ERROR' "$d/coins-export.log"; then exit 1; fi
