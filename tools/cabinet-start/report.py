"""Summarize cabinet startup phases from disposable Web exports."""
import json
from pathlib import Path
from statistics import median
import sys

for name in sys.argv[1:]:
    lines = Path(name).read_text().splitlines()
    if lines.count('CPU DONE') != 1 or any('FAIL' in l or 'ERROR' in l for l in lines):
        raise ValueError(f'incomplete run {name}')
    data, = [json.loads(l[4:]) for l in lines if l.startswith('CPU [')]
    marks, frames, vega, nyx = data
    t = dict(marks)
    if (len(t) != len(marks) or len(frames) != 12 or frames[-1][2] >= 0
            or any(y[1] < x[1] for x,y in zip(marks,marks[1:]))):
        raise ValueError(f'invalid startup trace {name}')
    print(name, 'first draw ms', round(frames[0][1],1), 'hero sheets', vega, nyx)
    print('phase ms', {b:round((end-start)/1000,1)
                       for (_,start),(b,end) in zip(marks,marks[1:])})
    gaps = [(b[0]-a[0])/1000 for a,b in zip(frames,frames[1:])]
    print('median / worst gap ms', median(gaps), max(gaps))
