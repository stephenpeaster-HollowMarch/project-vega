"""Measure wall panes and shadows with iron present throughout."""
from pathlib import Path
from statistics import median
import json
import sys


def report(path):
    lines = Path(path).read_text().splitlines()
    assert lines[0] == 'CPU counts [2048,24,4,6,6]' and lines[-1] == 'CPU DONE'
    assert len(lines) == 66
    rows = {}
    for line in lines[1:-1]:
        step, mode, elapsed, digest = json.loads(line.removeprefix('CPU wall '))
        rows[step, mode] = elapsed/1000, digest
    for mode in range(4):
        assert len({rows[i, mode][1] for i in range(16)}) == 1
    assert len({rows[0, m][1] for m in range(4)}) == 4
    print(path, 'medians iron, panes, shadows, all',
          [round(median(rows[i, m][0] for i in range(16)), 2) for m in range(4)])
    for label, a, b in [('panes',3,2), ('shadows',3,1), ('combined',3,0)]:
        delta = [rows[i, a][0]-rows[i, b][0] for i in range(16)]
        print(label, 'paired median', round(median(delta),2), 'positive', sum(d>0 for d in delta))


for path in sys.argv[1:]:
    report(path)
