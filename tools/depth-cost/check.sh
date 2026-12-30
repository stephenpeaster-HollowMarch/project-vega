#!/usr/bin/env bash
set -eu
d=$(tail -1 build/depth/stage-path)
[[ "$d" == "$PWD"/build/depth/build/bridge.?????? ]] || exit 2
sed '/^ for order in /,$d' tools/depth-cost/probe.gd.inc >"$d/src/probe.gd"
cat tools/depth-cost/check.gd.inc >>"$d/src/probe.gd"
godot --headless --path "$d" --export-release Web >build/depth/check.log 2>&1
if grep -E 'SCRIPT ERROR|^ERROR' build/depth/check.log; then exit 1; fi
