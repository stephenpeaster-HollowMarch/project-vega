# First-draw profiling

Run with Godot Web templates, Playwright and Chromium from the repository root.

    stage=$(python3 tools/startup-profile/stage.py)
    CHROMIUM=/usr/bin/chromium node tools/startup-profile/run.cjs "$stage/build/web"

For alternating cold launches, prepare two exports and pass both Web directories to pairs.py. Use 0a7e2aa only for this branch comparison. The baseline argument substitutes main, bridge and heroine scripts only. All other files use the working tree.

    old=$(python3 tools/startup-profile/stage.py 0a7e2aa)
    CHROMIUM=/usr/bin/chromium python3 tools/startup-profile/pairs.py "$old/build/web" "$stage/build/web" --pairs 2

Use an idle host. Do not ship instrumented builds. Each sample starts a new browser with 4× CPU throttling. Disk caches may persist. Timings are engine milliseconds except the two raw constructor markers in microseconds. The paired runner converts those to milliseconds.

The first draw interval starts after scene setup and ends at the first post-draw signal. It includes scheduling, both canvas scripts and rendering. Both film loads occur inside main draw. The interval after the title script includes renderer work and is not a GPU timer.

A single 0a7e2aa software Chromium run measured 9,622 ms from setup to first post-draw. Main draw took 2,642 ms including 1,269 ms loading the play sheet and 1,159 ms loading the scene sheet. The title script took 89 ms. Another 6,653 ms elapsed after that script. This identifies where to investigate next. Network transfer and physical display latency are outside these measurements.
