# Startup resource probe

Use fresh Godot 4.7.2 stages. The fixture keeps each resource alive and
times its first synchronous load separately before constructing the bridge.
This changes the order of startup. It measures component cost, not total
time to the cabinet. The fixture checks the boss material, isolates the
actual stage boss, and hashes three poses and three breakup frames.
Only use the test exports locally.

From the repository root with Python 3, Playwright and Chromium installed:

```bash
set -eu
base=$(bash tools/bridge3d/prepare.sh)
test_stage=$(bash tools/bridge3d/prepare.sh)
cp tools/bridge3d/dreadnought_parts.glb "$base/stage/"
for d in "$base" "$test_stage"; do
  bash tools/boot-assets/stage.sh "$d"
done
export CPU_RATE=1 CHROMIUM=/usr/bin/chromium
for n in 1 2; do
  order=("$base" "$test_stage")
  if [[ $n == 2 ]]; then order=("$test_stage" "$base"); fi
  for d in "${order[@]}"; do
    node tools/airborne-cost/run.cjs "$d/build/web" >"$d/run$n.log"
  done
done
python3 tools/boot-assets/verify.py "$base" "$test_stage" \
  "$base/run1.log" "$test_stage/run1.log" "$base/run2.log" "$test_stage/run2.log"
```

On 1c7979b in software Chromium, Dreadnought parts loaded in 396.6 and
243.3 ms on the baseline and 123.0 and 133.8 ms with the optimization.
All six frame hashes matched in each launch. The two omitted imported
textures totaled 2,524,644 bytes. The remaining 48 texture payloads were
identical. Results do not establish physical phone timings.

The staging step leaves the original GLB and binary chunk intact. It drops
only the normal and metallic/roughness texture declarations that the
runtime material discards. Without Python 3, with a different asset, or
without the expected runtime overrides, staging retains the full GLB.
Recheck these assumptions before changing the material or model.
