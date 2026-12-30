# Branching film cut benchmark

Use a disposable bridge export containing the existing sword footage.
Run from the repo root with ffmpeg, Playwright and Chromium on Linux.
Keep the generated clips and raw captures local.

```bash
bash tools/phone-profile/cuts/prepare.sh build/boot508
# Set out to the printed directory
CHROMIUM=/usr/bin/chromium node tools/phone-profile/cuts/run.cjs "$out" >"$out/rows"
python3 tools/phone-profile/cuts/check.py "$out/rows"
```

Five silent 36-frame H.264 segments use 720×1080, 24 fps, no B frames
and a keyframe at each start. Each is about 1.30 MB with CBR padding.
The combined file remuxes those same streams in order. These are test
encodes of existing footage. The final charge sequence may decode
differently. Playwright intercepts all requests. The files are in local
blobs before playback, so network and audio transitions are excluded.

Each method starts a fresh browser with a 360×640 mobile viewport, DPR 2,
touch emulation and 4× Chromium CPU throttling. This does not reproduce
a phone decoder, GPU or thermal conditions. Four plays use endings A, B,
B, A. At the final frame callback the test either replaces the source,
starts the preloaded alternate player, or continues a joined timeline.
Only ending B needs a seek in the joined file. The alternate player
loads the upcoming shot during the current shot, assuming the choice
is known in time. Its opacity changes on the incoming frame callback.

Gap is incoming first observed presentationTime minus outgoing last
presentationTime from requestVideoFrameCallback. Excess subtracts
41.67 ms. These timestamps measure browser scheduling. They cannot prove
which pixels appeared on glass, particularly during opacity changes.
Missing callbacks can reflect skipped observations or dropped frames.
Linux proportional set size sums Chromium processes reported by CDP,
sampled about every 250 ms. Peaks include browser caches, blobs and
retained resources across four plays. Short spikes can escape sampling.

## First run, Chromium 156.0.8078.79

Twelve cut intervals per method. Memory is sampled peak above the blank
page, with absolute browser PSS in parentheses.

| Method | Median ms | Excess ms | Max ms | Peak MiB | Cuts missing first callback |
|---|---:|---:|---:|---:|---:|
| Replace source | 67.5 | +25.8 | 224.0 | 66.5 (317.3) | 1 |
| Swap players | 41.6 | −0.1 | 75.0 | 92.2 (339.1) | 12 |
| Joined | 33.2 | −8.5 | 33.6 | 90.2 (341.5) | 0 |

Prefer continuous playback for the common shots and most frequent ending.
Only two joined cuts exercised a seek (31.3 and 15.6 ms). Negative excess
does not imply better cadence. The last frame may be shortened by seeking
as soon as its callback runs. One seek's expectedDisplayTime even preceded
the outgoing estimate by 0.5 ms, despite ordered compositor submissions.
The analyzer flags overlapping predictions and uses presentationTime for
all methods. Check frame dwell and final pixels on a physical phone
before shipping. A standby player can submit its first frame while hidden
before callback registration, so swap results do not establish that frame
zero was displayed. No game page changes.
