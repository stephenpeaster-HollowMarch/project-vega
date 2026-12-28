# Bullet Belles development handoff

## Current milestone

A readable 3D bridge battle in Godot 4.7.2 with the full enemy count. Preserve the working 2D game and feedback flow while testing independently. Stephen approved Vega v04, the left cel-shaded finish and a reactive HUD portrait. The three rigid studies in tools/vega-lab are disposable. Metatron is researching production methods and has all three reference sheets. Review her findings before selecting a production pipeline. New art direction and primary animation require Stephen's review.

## Next engineering work

1. Drive the native 3D crowd with a repeatable real Battle replay in a separate test scene. Include squad losses, cache and boss, verify count and positions at checkpoints against the simulation. Keep the synthetic stress cases.
2. Measure actual rendered frame intervals using Compatibility rendering on web and native builds. Compare baseline, animated crowd and hero costs separately. Preserve all enemies. Do not infer hardware performance from a headless run.
3. Prototype controlled cel lighting and a rotating bust inspection scene with neutral lighting and close and gameplay views. Use the chosen reference. Keep rough meshes out of production.
4. Prioritize reproducible playtest issues as they arise. Verify hero-specific defeat text and preserve existing replay compatibility.

## Verified baseline

Run from the repository root with Godot installed. The existing scratch environment sets XDG_DATA_HOME, XDG_CONFIG_HOME and XDG_CACHE_HOME to /workspace/scratch/data, /workspace/scratch/config and /workspace/scratch/cache.

```sh
godot --headless -s tests/battle.gd
godot --headless -s tests/portrait.gd
godot --headless --fixed-fps 60 -s tools/horde/benchmark.gd
```

Optionally append `-- /absolute/path/to/Vega-Sunset.glb` exported from the separate viewer. For on-screen timings omit both headless and fixed-fps flags. Each size warms up for 30 frames and measures 180. The native benchmark uses one MultiMesh of placeholder capsules and a simple looping formation. The initial headless run loaded the Sunset GLB and updated 128, 512, 1024 and 2048 transforms. At 2048 the median was 102 microseconds and p95 was 267 microseconds on this cloud machine. This measures CPU buffer preparation and submission only.

Keep this handoff current as work lands. Keep private reports, recordings and screenshots outside Git and Relay.
