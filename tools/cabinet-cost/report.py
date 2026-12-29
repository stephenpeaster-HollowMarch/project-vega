"""Compare two cabinet runs, original first. All times in ms."""
import json
from pathlib import Path
from statistics import median
import sys

frames = [1,16,18,19,22,29,30,31,32,39,43,44,45,55,56,57,65,66,67,72,79,80,81,84,85,87,89]


def read(path):
    lines = Path(path).read_text().splitlines()
    rows = [json.loads(s[4:]) for s in lines if s.startswith('CPU [')]
    pixels = [json.loads(s[11:]) for s in lines if s.startswith('CPU pixels ')]
    if 'CPU DONE' not in lines or any('FAIL' in s or 'ERROR' in s for s in lines):
        raise ValueError(f'{path}: failed or incomplete')
    if ([r[:2] for r in rows] != [[lap,i] for lap in range(2) for i in range(90)]
            or any(len(r) != 8 for r in rows)
            or [r[:2] for r in pixels] != [[lap,i] for lap in range(2) for i in frames]
            or any(len(r) != 4 for r in pixels)):
        raise ValueError(f'{path}: unexpected sequence')
    print(path)
    for name, start, end in [('title',1,18),('coin',18,30),('selection',30,70),
                             ('start',70,81),('scores',84,87)]:
        group = [r for r in rows if start <= r[1] < end]
        print(name, 'median redraw + tube, front, through draw',
              [median(v)/1000 for v in zip(*[(sum(r[3:6]),r[6],r[2]) for r in group])])
    return pixels


old, new = map(read, sys.argv[1:])
for a, b in zip(old, new):
    if a != b:
        raise ValueError(f'pixel mismatch at visit/frame {a[:2]}: {a[2:]} vs {b[2:]}')
print(len(old), 'matching pairs of tube and screen hashes')
