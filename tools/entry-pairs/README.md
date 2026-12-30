# Audio and split-pack transition comparison

Use the archived stock and retained exports and build/profile.cjs from
[the boundary probe](../music-ready/BOUNDARY.md). Run in a fresh output
directory. The script creates symbolic links into the two local exports
and skips completed runs on restart. Do not publish these directories.

```bash
bash tools/entry-pairs/run.sh "$out" build/entry-pairs
python3 tools/entry-pairs/results.py build/entry-pairs
```

Audio combines the stock single pack with the paced audio loader (163
mixes, boss ready before first play). Pack uses the retained split build
with stock audio (zero mixes, first boss play registers the sample).
Both use identical engine WASM. The split treatment includes deferred
construction and retained celebration sheets, so this comparison alone
cannot attribute changes to network traffic. Chromium SwiftShader,
270×480, CPU rate 1, simulated 40 Mbps and 40 ms latency. One browser
at a time. Pair two reverses run order.

The pilot reached waves two and three at ticks 6348 and 11129 with 256
and 268 recruits. All six won at tick 17003 with 278 recruits. Audio
source sequence, sample lengths, channels, rates and loops matched.
The report checks hold state, frame accounting and split setup order.
Each cell below shows audio / pack in milliseconds.

| Pair | Wave | Entry frame | Worst held frame | Through resume |
| --- | --- | --- | --- | --- |
| 1 | 2 | 486.5 / 330.8 | 612.6 / 487.4 | 2135.2 / 1763.7 |
| 1 | 3 | 375.9 / 515.4 | 375.9 / 926.6 | 937.4 / 2510.4 |
| 2 | 2 | 428.4 / 198.0 | 428.4 / 563.5 | 1583.1 / 1513.6 |
| 2 | 3 | 438.7 / 417.9 | 438.7 / 628.0 | 1360.7 / 1817.1 |
| 3 | 2 | 811.4 / 270.0 | 811.4 / 493.8 | 1919.7 / 1851.9 |
| 3 | 3 | 367.6 / 232.6 | 367.6 / 404.9 | 1010.1 / 1006.7 |

Through resume spans the final draw of the previous wave through the
first advancing draw, including the intentional knockout hold. The
longest audio pause contained 1685.0 ms between measured callbacks,
386.5 ms script and 63.7 ms draw. The longest pack pause contained
1854.3, 588.6 and 67.5 ms respectively. Its download finished 175.4 s
before the gate. Every split gate had data ready. Script time through
resume increased in all six split comparisons even though entry improved
in five. The largest component lies outside the timed callbacks and
cannot be assigned to GPU work from this trace. Keep stock and isolate
wave-three setup before integration. No physical phone was tested.
