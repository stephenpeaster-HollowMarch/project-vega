#!/usr/bin/env bash
set -euo pipefail
d=$1
cp tools/boot-assets/check.gd "$d/stage/boot_check.gd"
sed 's@src/main.gd@stage/boot_check.gd@' src/main.tscn >"$d/src/main.tscn"
godot --headless --path "$d" --import >"$d/import.log" 2>&1
godot --headless --path "$d" --export-release Web >"$d/export.log" 2>&1
if grep -E '^ERROR|SCRIPT ERROR' "$d"/{import,export}.log; then exit 1; fi
