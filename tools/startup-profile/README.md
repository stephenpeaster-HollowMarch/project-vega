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
