set -eu
cd "$(dirname "$0")/../.."
d=$(bash tools/bridge3d/prepare.sh)
godot --path "$d" --headless --import > "$d/import.log" 2>&1
if [ "${BELLES_RIG_ONLY:-0}" = 1 ]; then
  timeout 30 godot --path "$d" --headless -s tests/check_import.gd
fi
timeout 30 godot --path "$d" --headless -s tests/parity.gd
timeout 60 godot --path "$d" --headless -s tests/input.gd
godot --path "$d" --headless --export-release Web > "$d/export.log" 2>&1
mkdir -p build/web/bridge
cp "$d"/build/web/* build/web/bridge/
echo "Staged at $d"
