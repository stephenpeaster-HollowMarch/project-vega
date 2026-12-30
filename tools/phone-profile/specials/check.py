"""Check fixed-step Nyx trials and report per-frame medians in microseconds."""
import json
import math
from pathlib import Path
from statistics import median
import sys

runs = {}
scale = {}
for line in Path(sys.argv[1]).read_text().splitlines():
    assert "ERROR" not in line, line
    if line.startswith("NYX "):
        run, side, blast, rows = json.loads(line[4:])
        assert (run, side) not in runs and blast == 351
        assert [row[0] for row in rows] == list(range(-60, blast + 121))
        assert rows[60][1] == 420 and rows[60][3] == 60
        assert rows[blast+60][1:3] == [262, 27]
        runs[run, side] = rows
    if line.startswith("SCALE "):
        n, run, killed, left, pull, burst = json.loads(line[6:])
        assert killed == math.ceil(.92*n) and left + killed == n
        assert (n, run) not in scale
        scale[n, run] = [pull, burst]

assert set(runs) == {(i, j) for i in range(8) for j in range(3)}
counts = [60, 120, 210, 320, 420]
assert set(scale) == {(n, i) for n in counts for i in range(21)}
frames = {}
for f in range(-60, 472):
    times = [median(runs[i, side][f+60][4] for i in range(1, 8)) for side in range(3)]
    parts = [median(runs[i, 2][f+60][5][j] for i in range(1, 8)) for j in range(4)]
    frames[f] = times + parts

print('stock, candidate, instrumented, well (includes burst), burst (includes repel), repel, shoot')
for lo, hi in [(-60, 0), (0, 351), (351, 352), (352, 472), (-60, 472)]:
    print(lo, hi-1, [median(col) for col in zip(*(frames[f] for f in range(lo, hi)))])
for f in sorted(frames, key=lambda f: -frames[f][0])[:3]:
    print('peak', f, runs[1, 0][f+60][1:3], frames[f])
print('slots, swallowed, isolated pull, burst')
for n in counts:
    print(n, math.ceil(.92*n), *[median(col) for col in zip(*(scale[n, i] for i in range(1, 21)))])
