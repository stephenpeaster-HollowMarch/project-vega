"""Compare synchronized frame times within each matched block."""
import json
from pathlib import Path
from statistics import median
import sys

reference = None
for path in sys.argv[1:]:
    lines = Path(path).read_text().splitlines()
    assert lines[-1] == 'CPU DONE' and not any('ERROR' in x for x in lines)
    assert 'CPU fixture [2,2048,24,2,20,true]' in lines
    hashes = json.loads(lines[-2].removeprefix('CPU hashes '))
    assert len(set(hashes)) == 3 and reference in (None, hashes)
    reference = hashes
    rows = [json.loads(x.removeprefix('CPU block ')) for x in lines if x.startswith('CPU block ')]
    assert len(rows) == 24 and all(len(r) == 3 and min(r) > 0 for r in rows)
    print(path)
    for i, name in enumerate(('recolor', 'plain', 'current')):
        print(name, round(median(row[i] for row in rows)/1000, 3))
    for i, j in ((2, 0), (2, 1), (0, 1)):
        delta = [(row[i]-row[j])/1000 for row in rows]
        mid = median(delta)
        mad = median(abs(d-mid) for d in delta)
        print(f'{i}-{j} median {mid:+.2f} ms MAD {mad:.2f} ms faster {sum(d<0 for d in delta)}/24')
