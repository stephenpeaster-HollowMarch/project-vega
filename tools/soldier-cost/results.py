"""Validate identical instance and triangle counts before comparing submission modes."""
import json
import sys
from collections import defaultdict
from math import ceil
from pathlib import Path
from statistics import median

data = defaultdict(list)
memory = set()
for path in sys.argv[1:]:
    rows = [json.loads(line) for line in Path(path).read_text().splitlines()]
    assert len(rows) == 18
    order = [1, 3, 4, -3, -4]
    for offset, sequence in [(0, order), (9, order[::-1])]:
        for i in range(4):
            tag, count, delta = rows[offset+i]
            assert tag == 'memory' and count == i+1 and delta > 0
            memory.add(delta/count)
        for i, mode in enumerate(sequence):
            tag, value, frames = rows[offset+4+i]
            assert tag == 'frames' and value == mode and len(frames) == 30
            for units, cpu, gap, draws, triangles in frames:
                assert units == 60 and draws == abs(mode) and triangles == 240
                assert gap > 0 and cpu >= 0
            data[mode].append(frames)
assert len(memory) == 1
size = memory.pop()
print('bytes per sheet', size)
print('mode, sampled MiB, median CPU ms, median gap ms, p95 gap ms, per-page medians')
for mode, pages in data.items():
    cpu = [frame[1]/1000 for page in pages for frame in page]
    gaps = sorted(frame[2]/1000 for page in pages for frame in page)
    print(mode, round(size*(abs(mode) if mode<0 else 1)/2**20, 2), median(cpu),
          round(median(gaps), 2), gaps[ceil(.95*len(gaps))-1],
          [round(median(frame[2] for frame in page)/1000, 2) for page in pages])
