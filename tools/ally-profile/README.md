# Squad synchronization benchmark

Run from the repository root with revision e08570f available, Godot Web templates, Playwright and Chromium.

    stage=$(python3 tools/ally-profile/stage.py)
    godot --headless --path "$stage"
    CHROMIUM=/usr/bin/chromium node tools/ally-profile/run.cjs "$stage/build/web"

Use this temporary export for testing only. The script compares the original placement and synchronization functions against the working tree in the same scene. Over 480 frames it checks all 24 slot positions, packed transforms and shader data, visible counts and fallen timers through movement, shoves, hazards and changing squad sizes. It then alternates implementations for 22 batches of 96 synchronizations each, dropping two warmups and reporting median microseconds per synchronization. CPU time includes buffer submission, excluding GPU completion.

On Chromium with software rendering and 4x CPU throttling, a full formation took 596 → 278 µs without hazard marks and 783 → 576 µs with a mark. This is a component comparison. Device FPS and network latency remain unmeasured.
