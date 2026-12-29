#!/usr/bin/env bash
# Run from the repository root. Keep raw traces in the disposable stage.
set -euo pipefail
tool=tools/boss-fill
stage=$(bash tools/bridge3d/prepare.sh)
echo "Disposable stage: $stage"
cp "$tool/check.gd" "$stage/stage/check.gd"
sed -i 's@src/main.gd@stage/check.gd@' "$stage/src/main.tscn"
grep -q 'res://stage/check.gd' "$stage/src/main.tscn"
godot --headless --path "$stage" --import >"$stage/import.log" 2>&1
godot --headless --path "$stage" --export-release Web >"$stage/export.log" 2>&1
if grep -E 'SCRIPT ERROR|^ERROR:' "$stage"/{import,export}.log; then exit 1; fi
export CHROMIUM=${CHROMIUM:-/usr/bin/chromium}
for run in 16a 19a 19b 16b; do
  node "$tool/run.cjs" "$stage/build/web" "${run:0:2}" >"$stage/$run.log"
done
python3 "$tool/report.py" "$stage"/{16a,19a,19b,16b}.log
