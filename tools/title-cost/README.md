# Opaque title rendering check

Run from the project root with Godot Web templates, Playwright and Chromium.

    stage=$(bash tools/title-cost/export.sh)
    CHROMIUM=/usr/bin/chromium node tools/startup-profile/run.cjs "$stage/build/web"

Use only the disposable test export. The script waits for shader warmup, compares all three themes with 3D rendering on and off, then exercises commander selection, returning home, deploying and freeing the game. Any pixel mismatch or failed viewport restoration fails the run. Frame timing uses six post-draw intervals per condition and excludes image readback.

At 270 × 480 CSS pixels in software Chromium with 4× CPU throttling, all three themes matched exactly. Visible 3D draw calls fell from 11 to 0. Average frame intervals per theme were 155 / 170 / 139 ms with the world active and 57 / 36 / 35 ms with it suspended. These short samples describe idle menu rendering only. They do not predict gameplay FPS or device startup time.

This optimization relies on the current opaque full-screen title. Revisit it if the menu starts displaying a live 3D background.
