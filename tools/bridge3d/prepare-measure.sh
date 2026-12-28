set -eu
cd "$(dirname "$0")/../.."
d=$(bash tools/bridge3d/prepare.sh)
cp tools/bridge3d/{compare,sustained,render_cost}.gd "$d/stage/"
sed 's@res://src/main.gd@res://stage/sustained.gd@' tools/bridge3d/stream.gd > "$d/stage/stream.gd"
godot --headless --path "$d" --import >"$d/import.log" 2>&1
timeout 30 godot --headless --path "$d" -s tests/parity.gd -- --optimized >&2
echo "$d"
