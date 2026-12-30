#!/usr/bin/env bash
set -eu
d=$(realpath "$1")
[[ "$d" == "$PWD"/build/bridge.* && -f "$d/stage/troops.png" ]] || exit 2
test ! -e "$d/src/bolt_check.gd"
cmp src/main.tscn "$d/src/main.tscn"
test ! -e "$d/src/bolt_variant.gd"
cmp src/arms.gd "$d/src/arms.gd"
trap 'cp src/main.tscn "$d/src/main.tscn"; unlink "$d/src/bolt_check.gd"; unlink "$d/src/bolt_variant.gd"' EXIT
cp tools/bolt-cost/check.gd "$d/src/bolt_check.gd"
sed 's@src/main.gd@src/bolt_check.gd@' src/main.tscn >"$d/src/main.tscn"
# Reuse the exact random path generator and glow calls of the staged weapon.
test "$(grep -c 'canvas.draw_polyline(line,' src/arms.gd)" = 3
sed -E '/^func bolt\(/,/^func rockets\(/ {
 s/canvas.draw_polyline\(line,/stroke(line,/
 s/^( +)canvas.reactions.glow/\1if grouped: flush(canvas)\n&/
}' src/arms.gd >"$d/src/bolt_variant.gd"
cat tools/bolt-cost/batch.inc >>"$d/src/bolt_variant.gd"
godot --headless --path "$d" --export-release Web >"$d/bolt-export.log" 2>&1
if grep -E '^ERROR|SCRIPT ERROR' "$d/bolt-export.log"; then exit 1; fi
