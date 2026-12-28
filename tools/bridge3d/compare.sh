set -eu
dir=$1
for mode in baseline optimized; do
  timeout 30 xvfb-run -a godot --path "$dir" --audio-driver Dummy --resolution 540x960 -s stage/compare.gd -- "--$mode" | grep '^frame ' > "$dir/$mode.txt"
  test "$(sort -u -k3 "$dir/$mode.txt" | wc -l)" = 3
done
diff -u "$dir/baseline.txt" "$dir/optimized.txt"
cat "$dir/optimized.txt"
