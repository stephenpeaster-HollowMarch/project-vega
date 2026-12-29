# Airborne squad profiling

Run from the repository root with Godot 4.7.2 Web templates, reference commit cfffd97, Playwright and Chromium available.

    stage=$(python3 tools/airborne-cost/stage.py)
    CPU_RATE=4 CHROMIUM=/usr/bin/chromium node tools/airborne-cost/run.cjs "$stage/build/web" > "$stage/browser.log"
    python3 tools/airborne-cost/report.py "$stage/browser.log"

The temporary project renders 26 deterministic launches on an isolated canvas. Never ship this test export. It checks the reference and candidate pixel buffers during hit-stop, ascent, flight, bounce and fade. Eight poses with zero, two and eight light lines must match exactly, and successive poses must differ.

The timed section isolates lighting queries. For two and eight light
lines, each sample evaluates 16 points per soldier across 26 trajectories.
The fixture checks all 832 results for exact equality. Four warmup blocks
precede 24 paired blocks, alternating the implementation measured first.
The reporter divides each batch by 16 to express the cost per 26 queries.
Pass multiple logs from the same CPU setting to pool them.

## Results against cfffd97

| Chromium CPU | Lights | Original µs | Candidate µs | Median paired change µs | Faster pairs |
| --- | ---: | ---: | ---: | ---: | ---: |
| Normal | 2 | 38 | 31 | −6 | 13/24 |
| Normal | 8 | 125 | 97 | −38 | 19/24 |
| 4× slowdown | 2 | 206 | 194 | −9 | 12/24 |
| 4× slowdown | 8 | 597 | 469 | −125 | 19/24 |

Reading both packed endpoints once per beam helped most under eight lights.
The two-light result is inconclusive. These numbers include the common
Callable overhead and exclude other drawing, GPU work and readback.
They describe a microbenchmark in software Chromium, not device FPS.
All 48 pixel comparisons across both runs passed.

A separate broader draw submission trial helped with two lights but
regressed with eight across 72 paired samples per CPU setting. Keep the
original canvas submission and antialiasing. Dust still dominates the
full 26-body draw cost.
