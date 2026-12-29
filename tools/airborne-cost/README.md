# Airborne squad profiling

Run from the repository root with Godot 4.7.2 Web templates, revision 1fef3fc, Playwright and Chromium available.

    stage=$(python3 tools/airborne-cost/stage.py)
    CPU_RATE=4 CHROMIUM=/usr/bin/chromium node tools/airborne-cost/run.cjs "$stage/build/web" > "$stage/browser.log"
    python3 tools/airborne-cost/report.py "$stage/browser.log"

The temporary project renders 26 deterministic launches on an isolated canvas. Never ship this test export. It checks the reference and candidate pixel buffers during hit-stop, ascent, flight, bounce and fade. Eight poses with zero, two and eight light lines must match exactly, and successive poses must differ.

The timing pass measures the script call and draw command submission at 180 ms after launch. It excludes readback and asynchronous rendering. The two diagnostic variants remove only the dust block or only the lighting block from the reference in the disposable project. No diagnostic switches exist in the game. After four warmup blocks, the test runs every permutation of the four implementations once per lighting level. Reported changes are medians of within-block differences. Negative values are faster. Use CPU_RATE=1 to repeat without throttling.

These software Chromium measurements isolate draw submission. They cannot establish physical device frame rates or GPU time.

## Results against 1fef3fc

All 24 image pairs matched at each CPU setting. Times below are microseconds, with 24 samples per implementation per row.

| CPU rate | Lights | Reference median | Candidate median | Paired change | Remove dust | Remove lighting |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 1× | 2 | 2,500 | 2,250 | −300 | −1,500 | −150 |
| 1× | 8 | 2,300 | 2,200 | −200 | −1,300 | −150 |
| 4× slowdown | 2 | 18,650 | 16,650 | −800 | −9,750 | +2,050 |
| 4× slowdown | 8 | 22,900 | 17,100 | −3,400 | −12,950 | −2,200 |

The candidate keeps all dust circles and shadows antialiased, submits them directly to the same canvas item, reuses each body's arc value, and skips the lighting lookup when there are no light lines. Dust was the largest consistent contributor. Throttled measurements varied considerably, including a sign reversal for lighting. Treat the absolute savings as preliminary.
