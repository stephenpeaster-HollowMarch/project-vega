"""Validate matched active masks before reporting paired submission-to-readback times."""
import json
from pathlib import Path
from statistics import median
import sys


def analyze(path):
    lines = Path(path).read_text().splitlines()
    assert lines[-1] == "CPU DONE" and len(lines) == 97
    rows = {}
    for line in lines[:-1]:
        effect, step, count, mode, us, digest = json.loads(line.removeprefix("CPU mask "))
        assert count == (8 if step % 4 == 1 else 20)
        rows[effect, step, mode] = us/1000, digest
    for effect in range(2):
        for step in range(16):
            empty, stock, candidate = [rows[effect, step, m][1] for m in range(3)]
            assert empty != stock == candidate, (effect, step, empty, stock, candidate)
        for count in [8, 20]:
            steps = [i for i in range(16) if (i % 4 == 1) == (count == 8)]
            times = [[rows[effect, i, m][0] for i in steps] for m in range(3)]
            empty, stock, candidate = times
            print(path, ['overdrive', 'well'][effect], count, 'median ms off/stock/boxed',
                  [round(median(t), 2) for t in times], 'paired mask cost / savings',
                  [round(median(a-b for a,b in zip(stock, t)), 2) for t in (empty, candidate)])


for path in sys.argv[1:]:
    analyze(path)
