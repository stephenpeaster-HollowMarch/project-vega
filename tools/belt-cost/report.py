"""Validate the isolated layer controls and summarize paired times."""
import json
from pathlib import Path
from statistics import median
import sys


def report(path):
    lines = Path(path).read_text().splitlines()
    assert lines[-1] == 'CPU DONE' and len(lines) == 106
    belts = {}
    edges = {}
    for line in lines[:-1]:
        tag, payload = line[4:].split(' ', 1)
        if tag == 'belt':
            step, mode, x, count, beams, cpu, elapsed, digest = json.loads(payload)
            assert x == [270,90,450][step % 3] and count == beams == 20
            belts[step, mode] = cpu / 8000, elapsed / 1000, digest
        elif tag == 'edge':
            step, visible, elapsed, digest = json.loads(payload)
            edges[step, visible] = elapsed / 1000, digest
        else:
            assert tag == 'frozen' and 1.48 <= float(payload) < 1.88
            print(path, 'sweep time', payload)
    for i in range(24):
        assert len({belts[i,m][2] for m in range(3)}) == 3, i
    for label, steps in [('all', range(24)), ('center', range(0,24,3)), ('side', [i for i in range(24) if i%3])]:
        print(label, 'CPU cage/gem', [round(median(belts[i,m][0] for i in steps),3) for m in (1,2)],
              'draw cage-off/gem-off/gem-cage',
              [round(median(belts[i,m][1]-belts[i,n][1] for i in steps),2) for m,n in [(1,0),(2,0),(2,1)]])
    for mode in (True, False):
        assert len({edges[i,mode][1] for i in range(16)}) == 1
    assert edges[0,True][1] != edges[0,False][1]
    print('paired sweep ms', round(median(edges[i,True][0]-edges[i,False][0] for i in range(16)),2))


for path in sys.argv[1:]:
    report(path)
