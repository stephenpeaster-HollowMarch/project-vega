# Full squad browser aspect benchmark

Run `bash tools/boss-fill/run.sh` at the repo root with Godot 4.7.2 Web
templates, Playwright and Chromium available. CHROMIUM sets the executable.
WIDTH defaults to 360 and should be a multiple of nine. The script uses a
disposable 3D export, loopback only, with a fresh browser per trial.
Never distribute the benchmark export.

The fixture loads the first boss, 300 recruits and an initial queue of
2,048 attackers. The game's own 24 visible ally instances stay in place.
Damage and casualties continue naturally. Each rendered frame advances two
60 Hz simulation ticks. This isolates the workload from browser pacing.
The script discards 24 frames before measuring the next 24. It checks for
a live visible boss, a full squad, intact ally count and the original
quality setting on every sample. The runner verifies actual canvas size.
The report compares matching simulation frames, rejecting differences in
boss HP, live enemies, submitted enemy instances, ally instances or shots.

The 9:19 canvas has 18.75% more pixels at equal width. Both layouts retain
4× MSAA. The taller layout exposes 90 additional logical units above and
below. Test order is 9:16, 9:19, 9:19, 9:16 to reverse the ordering for
the second pair. The post-draw interval includes browser scheduling and
render backpressure. The ticks column covers both simulation steps. Draw
measures Godot's pre-draw to post-draw span, without a GPU fence. Neither
column measures GPU completion. This is software Chromium and does not
estimate phone FPS or isolate pure fill rate.

## Measurements

Tested ccd56a5 with the 8874d65 lighting optimization in Chromium with
SwiftShader. All 96 measured frames passed. Both layouts went from
1,659 to 1,276 live enemies across the sample, with identical boss HP,
shot counts and instance counts on matching frames.

| Trial | Canvas | Median interval (ms) | Median two ticks (ms) | Median draw (ms) |
| --- | --- | ---: | ---: | ---: |
| A1 | 360×640 | 560.00 | 4.10 | 4.75 |
| B1 | 360×760 | 623.50 | 2.80 | 5.55 |
| B2 | 360×760 | 544.80 | 2.50 | 6.35 |
| A2 | 360×640 | 488.00 | 2.30 | 4.45 |

Both tall runs had higher overall medians. When pairing the same battle
frames, B1 took longer on 12/24 frames with a median relative difference
of −1.8%, and B2 on 20/24 with +11.5%. Paired ratios and ratios of run
medians measure different things. Rendering costs merit device profiling,
but the size of the penalty is uncertain. Preserve the current settings.
