# Cabinet world warmup

Run `bash tools/world-groups/run.sh` from the repository root with Godot
4.7.2 and its Web export templates, Python 3, Playwright and Chromium.
The script prints its temporary directory. Do not ship these exports.

This isolates first GPU use of materials. CPU scene construction, resource
loads, simulation and the cabinet keep their normal paths. In the disposable
scene only, assign the 3D geometry to three buckets by first encounter of
the override or first surface shader. Standard materials share a bucket.
Remember original layer masks and omit already excluded nodes. Restore the
next bucket after each post-draw. Check every saved mask on draw three.
The front variant includes the third bucket on the first draw.

Timing trials use a fresh browser with a 270 × 480 viewport, Chromium
software rendering, no CPU throttle, inert fullscreen and vibration hooks.
Inject touch events after the first draw at cabinet age ≥0.3 and after
selection opens. Record post-draw times from navigation. Coin gap measures
the next frame after the scripted tap, including the synchronous event
handler. It does not measure physical input latency. Deploy denotes the
first playing draw. Next denotes the following frame. No readbacks during
timings. Two additional launches per variant hold the cabinet to 30 Hz
steps and compare viewport hashes through the first six draws.

## Results on e5b1c41

Each variant has its own two baseline launches. Times are in milliseconds.

| Geometry per draw | First | Gap 1 | Gap 2 | Coin | Coin gap | Deploy | Next |
|---|---:|---:|---:|---:|---:|---:|---:|
| 12 + 11 + 39 | 8426 | 588 | 2018 | 11032 | 921 | 13721 | 15203 |
| Normal | 12713 | 27 | 450 | 13190 | 119 | 15136 | 16765 |
| Normal | 12161 | 133 | 506 | 12800 | 173 | 14965 | 16472 |
| 12 + 11 + 39 | 8322 | 1011 | 2659 | 11992 | 1068 | 15094 | 16288 |
| 51 + 11 | 9747 | 1613 | 552 | 11912 | 151 | 13804 | 14993 |
| Normal | 11161 | 27 | 488 | 11676 | 137 | 13714 | 15159 |
| Normal | 11609 | 32 | 521 | 12162 | 146 | 14604 | 16399 |
| 51 + 11 | 11409 | 1900 | 672 | 13981 | 250 | 16146 | 17719 |

All six cabinet hashes matched for each comparison. Three groups made
the cabinet appear earlier but the gap after the coin tap rose to
921–1068 ms. Moving the largest group to the first frame reduced the
post-tap penalty, yet both deployments were later than their controls.
Keep the shipped render order. Neither setup reduces total shader work.
These software results cannot establish performance on a physical phone.
