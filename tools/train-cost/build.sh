#!/usr/bin/env bash
set -euo pipefail
mkdir -p build
d=$(mktemp -d "$PWD/build/train.XXXXXX")
echo "$d"
mkdir -p "$d/stage" "$d/build/web"
touch "$d/build/.gdignore"
git archive c0fc58d project.godot export_presets.cfg src/main.tscn src/hazards.gd | tar -x -C "$d"
git archive c0fc58d:tools/bridge3d barrier.gd barriers.png {train,barrier,laser}.gdshader {light,iron}.gdshaderinc | tar -x -C "$d/stage"
for name in train_loco.glb train_wagon.glb; do
 digest=$(git show "c0fc58d:tools/bridge3d/$name" | sed -n 's/^oid sha256://p')
 echo "$digest  $1/$name" | sha256sum -c -
 cp "$1/$name" "$d/stage/"
done
sed -i '/save_records = true/d' "$d/src/main.tscn"
cp tools/train-cost/probe.gd.inc "$d/src/main.gd"
# Keep both paths in the same export. Only defer the two PackedScenes.
sed -E 's/^const (LOCO|WAGON):=preload\(.*$/var \1:PackedScene/' "$d/stage/barrier.gd" >"$d/stage/deferred.gd"
cat >>"$d/stage/deferred.gd" <<'GD'

func warm_train():
 if not LOCO: LOCO=load("res://stage/train_loco.glb")
 if not WAGON: WAGON=load("res://stage/train_wagon.glb")
GD
godot --headless --path "$d" --import >"$d/build/import.log" 2>&1
godot --headless --path "$d" --export-release Web >"$d/build/export.log" 2>&1
if grep -E 'SCRIPT ERROR|^ERROR' "$d"/build/*.log; then exit 1; fi
node tools/sheet-upload/run.cjs "$d/build/web" train | tee "$d/build/results.jsonl"
