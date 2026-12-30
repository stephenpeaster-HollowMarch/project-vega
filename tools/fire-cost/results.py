"""Compare matched blocks, retaining frame intervals and script timings separately."""
from collections import defaultdict
import json
from math import ceil
from pathlib import Path
from statistics import median
import sys

rows = [json.loads(line) for line in Path(sys.argv[1]).read_text().splitlines()]
assert ''.join(row[0] for row in rows) == 'ABDCBCADCDBADACB'
blocks = defaultdict(list)
for mode, samples, calls, triangles, digest, puffs, licks in rows:
    assert len(samples) == 8 and all(gap >= cpu >= 0 for cpu, gap in samples)
    assert calls > 0 and triangles >= 2048*4 and puffs > 0
    assert (licks > 0) == (mode in 'AB')
    blocks[mode].append((samples, calls, triangles, digest, puffs, licks))
for i in range(4):
    assert len({blocks[mode][i][3] for mode in 'ABCD'}) == 4

print('mode, draws, primitives, puffs, licks, median sync ms, median gap ms, p95 gap ms')
for mode in 'ABCD':
    work = {(c,t,p,l) for _,c,t,_,p,l in blocks[mode]}
    assert len(work) == 1, work
    samples = [s for block in blocks[mode] for s in block[0]]
    cpu = [s[0]/1000 for s in samples]
    gaps = sorted(s[1]/1000 for s in samples)
    print(mode, *work.pop(), round(median(cpu),2), round(median(gaps),2), gaps[ceil(.95*len(gaps))-1])

for a,b in ['AC','BD','BA','DC']:
    for index in [0,1]:
        def times(mode):
            return [median(s[index] for s in block[0])/1000 for block in blocks[mode]]
        changes = [x-y for x,y in zip(times(a), times(b))]
        print(a+'-'+b, ['sync','gap'][index], round(median(changes),2), [round(c,2) for c in changes])
