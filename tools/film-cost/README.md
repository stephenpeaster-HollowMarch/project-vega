# Full-screen Theora cost on Web Compatibility

Local timing fixture only. From the project root on Linux with Godot 4.7.2,
FFmpeg with libtheora, ffprobe, Playwright and Chromium installed:

```bash
set -eu
d=$(bash tools/film-cost/stage.sh)
export CHROMIUM=/usr/bin/chromium
for rate in 1 4; do
  CPU_RATE=$rate node tools/film-cost/run.cjs "$d/build/web"
done
```

The disposable project uses the existing silent sword rise footage, center
cropped at native height and encoded to a 10 s, 756×1344, 24 fps Theora
proxy (3,999,149 bytes here). Only the probe scene and test video are staged.
The original assets and production export are untouched. Do not ship the probe.

The browser runs at 360×640 DPR 1 with SwiftShader. Each launch starts a
fresh renderer with its pack already loaded by the time sampling begins.
After 20 frames and a one-second empty control, measure synchronous load
and assignment, play(), first Godot post-draw and first observed positive
stream position. Both last timestamps start immediately before load. Neither
is a visible-pixel timestamp. Measure six seconds of successive post-draw
intervals and a 1.5 second paused control with the same full-screen texture.
The 41.67 ms threshold is one source frame period. Long intervals indicate
risk to cadence, not an exact count of dropped video frames.

The release build returns zero for static allocation counters. Use Godot
texture bytes and asynchronous Linux RSS snapshots across Chromium renderer
processes. RSS includes unrelated engine allocations, reclaim and shared pages.
The GPU process is separate. These snapshots cannot establish peak decoder
memory. Do not add texture bytes to RSS.

## Results

Two launches per profile, second with RSS instrumentation. All times in ms.

| CPU | Open | First draw | Advancing | Movie p50 | Movie p95 | Over budget | Paused p95 |
|---|---:|---:|---:|---:|---:|---:|---:|
| Normal |77|140|239|17.1|31.0|7/320|27.2|
| Normal |55|122|202|16.6|22.1|1/357|39.9|
| 4× throttle |331|524|786|29.4|146.2|41/118|23.8|
| 4× throttle |165|408|795|43.6|168.6|52/95|28.5|

Texture use increased by exactly 4,064,256 bytes in all four tests and
returned to baseline after freeing the player. Early renderer RSS grew
17.6 and 18.0 MiB respectively, then fell below baseline even before
release. The movie advanced only 5.74 and 5.73 seconds in 6.02 and 6.16
seconds at 4×. Moving load earlier alone cannot solve the sustained stalls.
Test browser-native video decoding against this control before committing
to a playback path. Verify frame fidelity, timing and skip behavior separately.
This is an isolated proxy without combat load or audio, on software-rendered
Chromium. Neither the final cutscene nor a physical phone was tested.
