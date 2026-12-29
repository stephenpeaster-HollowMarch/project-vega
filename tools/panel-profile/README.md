# Conveyor panel CPU and image comparison

Run from the project root with Godot Web templates, Chromium, Playwright and the baseline revision d501450 available.

    stage=$(python3 tools/panel-profile/stage.py)
    CHROMIUM=/usr/bin/chromium node tools/panel-profile/run.cjs "$stage/build/web"

This disposable export runs both baseline and working tree panel functions with the same state. Change only panel code under test. Shared helpers use the working tree version. Each pair must render identical nonempty pixels. Timing excludes readback and GPU completion. The first four pairs at each scale are excluded from timing. Chromium uses software rendering and 4x CPU throttling. These are component timings, not device FPS.

At c1f4aed, an experimental 256-entry TextLine cache for caption width, outline and fill matched 192 pairs across four scales. Median microseconds for both panels rose from 4750 to 6000 at 64 recruits and from 4500 to 4600 at 300. Mean costs also rose in both cases. A prior single-scale run had mixed results. The experiment was discarded. With no local changes the harness provides a control comparison.
