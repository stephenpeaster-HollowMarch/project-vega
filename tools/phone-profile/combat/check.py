"""Compare all nine fixed boss samples against an equally trained control."""
import json
from pathlib import Path
import sys

runs = [json.loads(line) for line in Path(sys.argv[1]).read_text().splitlines()]
assert [r['mode'] for r in runs] == ['train','plain','early']
for run in runs:
    rows = run['rows']
    assert len(rows) == 9 and len({a['hash'] for a in rows}) == 9
    assert all((a['w'],a['h']) == (270,480) for a in rows)
    assert sum(a['misses'] for a in rows) == len(run['late'])
    print(run['mode'], 'initial misses', run['initial'], 'late misses', len(run['late']))
print('boss, age, plain/early misses, hits, link wait ms, submission ms, equal pixels')
differences = 0
for i, (training, plain, early) in enumerate(zip(*(run['rows'] for run in runs))):
    equal = training['hash'] == plain['hash'] == early['hash']
    differences += not equal
    print(['Dreadnought','Queen','Thresher'][i//3], [.2,1,4][i%3],
          *(f'{plain[k]:.1f}/{early[k]:.1f}' for k in ['misses','hits','wait','elapsed']), equal)
assert not differences, f'{differences} mismatches'
