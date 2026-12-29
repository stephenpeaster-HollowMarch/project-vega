# Startup checks

Use the Godot Web export templates, Playwright and Chromium. From the project root:

    stage=$(python3 tools/startup-profile/stage.py)
    CHROMIUM=/usr/bin/chromium node tools/startup-profile/run.cjs "$stage/build/web"
    cp tools/startup-profile/rig.gd "$stage/"
    godot --headless --path "$stage" -s rig.gd

For the browser control use stage.py 471e9e8 to restore the baseline main, bridge and heroine scripts in the disposable export. The native test requires the new constructor. Never distribute an instrumented build.

The browser reports engine milliseconds at main scene readiness, first and second post-draw signals, then elapsed milliseconds from deploy to its first post-draw after warmup. These exclude page download and do not measure physical screen presentation. Chromium runs at 4x CPU throttle with software rendering. Moving the bridge load past first draw made the title appear earlier but left 25,963 ms between the first two signals in one run. That variant was discarded.

Instead, skip vertex mask preparation only for the permanently hidden rigs behind film playback. The native check alternates constructors and compares every starting bone transform, sole, hip height, up vector and muzzle. Median setup across ten warm trials dropped from 18.41 to 0.29 ms for Vega and 22.58 to 1.46 ms for Nyx. These isolate constructor work. Full Web startup remains dominated by other work.

Single cold Web runs were noisy. Ready to first draw was 18,115 ms baseline and 24,438 ms with the rig change, deploy 266 and 271 ms respectively. No end-to-end Web speedup established. Repeat on hardware before integration.

## Paired Web runs

    old=$(python3 tools/startup-profile/stage.py 471e9e8)
    new=$(python3 tools/startup-profile/stage.py)
    CHROMIUM=/usr/bin/chromium python3 tools/startup-profile/pairs.py "$old/build/web" "$new/build/web" --pairs 2

Run on an idle host. Each pair uses two fresh Chromium processes and the order reverses on alternate pairs. CPU throttling is emulated. OS disk caches may persist. Each row reports milliseconds. Load includes script dependencies, create instantiates the bridge, and attach runs its scene setup including both rig constructors. The rigs column is a subset of attach. Remaining setup covers the rest of the main scene initialization. First draw measures from initialization to the first post-draw signal, including any intervening processing. Ready to menu includes all of these phases. Positive paired deltas mean the candidate took longer.

Two pairs on 471e9e8 versus b2827de reduced median combined rig setup from 641 to 38 ms. Ready-to-menu changes were +3,529 and −3,078 ms. Deploy changed by +108 and +63 ms. This small sample supports a component improvement only. No overall startup improvement was established. Script loading and the first draw interval were the largest remaining costs.

## Optional smaller film-backed Web export

    BELLES_RIG_ONLY=1 bash tools/bridge3d/build.sh

This requires the hidden rig path from b2827de. Use the default build for full mesh rendering, art previews, the native constructor comparison and baseline revisions. Only the disposable project gets import overrides. Godot 4.7.2 discards the embedded images for the two permanently hidden commander meshes and keeps the animation sheets. The build checks both commanders before exporting. Revisit the option if either mesh becomes visible again.

The uninstrumented Web data package went from 58,794,296 to 54,509,524 bytes. The only removed imported textures were the two hidden color and two hidden normal maps. All 29 shared compressed textures were byte-identical. This measures file size before HTTP compression. No device load-time result is implied.
