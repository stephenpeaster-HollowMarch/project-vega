"""Compare matched cold-start pairs and a forced deadline miss."""
import json
import sys
from pathlib import Path
from statistics import mean


def read(path):
    result = json.loads(Path(path).read_text())
    marks = result['marks']
    assets = {r[0]: r for r in result['resources']}
    assert marks['playing'] <= marks['steer'] <= marks['moved']
    initial = assets['/index.pck'][3]
    print(Path(path).stem, 'PCK bytes', initial, 'movement ms', round(marks['moved']))
    if 'mounted' in marks:
        parts = [assets[f'/index{i}.pck'] for i in range(1, 14)]
        assert all(marks['moved'] <= r[1] < r[2] <= marks['mounted'] for r in parts)
        assert [i for i, _ in result['copyMs']] == [i for i, _ in result['mountUs']] == list(range(1,14))
        print(' deferred bytes', sum(r[3] for r in parts),
              'ready after movement ms', round(marks['mounted']-marks['moved']),
              'max copy ms', round(max(v for _, v in result['copyMs']), 2),
              'max mount ms', max(v for _, v in result['mountUs'])/1000)
        if 'waiting' in marks:
            assert marks['moved'] < marks['waiting'] < marks['mounted'] <= marks['resumed']
            print(' wait ms', round(marks['resumed']-marks['waiting']))
    return initial, marks


if len(sys.argv) != 6:
    sys.exit('Expected base1 base2 normal1 normal2 late JSON results')
a, b, c, d, late = map(read, sys.argv[1:])
assert a[0] == b[0] > c[0] == d[0] == late[0]
assert all('mounted' not in x[1] for x in (a,b))
assert all('mounted' in x[1] and 'waiting' not in x[1] for x in (c,d))
assert 'resumed' in late[1]
print('initial PCK reduction %', round(100*(1-c[0]/a[0]),2))
for k in ('coin-ready','moved'):
    baseline = mean(x[1][k] for x in (a,b))
    split = mean(x[1][k] for x in (c,d))
    print(k, 'mean ms', round(baseline), round(split), 'saved', round(baseline-split))
