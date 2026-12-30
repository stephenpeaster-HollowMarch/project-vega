"""Paired flame timings in ms, with eight CPU updates per sample."""
from pathlib import Path
from statistics import median
import json
import sys


def report(path):
    lines = Path(path).read_text().splitlines()
    assert lines[-1] == 'CPU DONE' and len(lines) == 91
    data = {}
    for line in lines[:-1]:
        step, mode, count, sync, sort, area, peak, elapsed, digest = json.loads(line.removeprefix('CPU jet '))
        assert 50 <= count <= 63 and 0 <= sort <= sync
        data[step, mode] = count, sync/8000, sort/8000, area, peak, elapsed/1000, digest
    active, draw, saved = [], [], []
    for step in range(30):
        off, stock, edge = [data[step, mode] for mode in range(3)]
        assert off[-1] != stock[-1] == edge[-1], (step, off, stock, edge)
        active.append(stock)
        draw.append(stock[5]-off[5])
        saved.append(stock[5]-edge[5])
    assert len({row[-1] for row in active}) == 30
    print(path, 'count range', min(r[0] for r in active), max(r[0] for r in active))
    print('medians count/sync/sort/area/peak/stock', [round(median(c), 3) for c in list(zip(*active))[:6]])
    print('paired draw / edge savings', round(median(draw), 3), round(median(saved), 3))


for path in sys.argv[1:]:
    report(path)
