"""Compare instrumented stock and ready browser runs, with separate PCM checks."""
import json
from pathlib import Path
import sys


def load(path, mode, verify):
    lines = path.read_text().splitlines()
    assert 'BBEND Retry' in lines and not any('ERROR' in line for line in lines)
    result, = [json.loads(line[9:]) for line in lines if line.startswith('BBRESULT ')]
    assert result['audio'][0] == 'running'
    tracks = [line.split()[2:] for line in lines if ' BBTRACK ' in line]
    starts = result['starts']
    names = [row['name'] for row in starts]
    expected = (['menu','battle','boss','overdrive','well']*2 if verify else
                ['menu','battle','overdrive','battle','boss','battle'])
    assert names == expected == [row[0] for row in tracks]
    for i, (name, _, registered) in enumerate(tracks):
        assert registered == ('true' if mode=='ready' or name in names[:i] else 'false')
    shape = [(r['name'],r['frames'],r['rate'],r['channels'],r['loop'],r['loopStart'],r['loopEnd'])
             for r in starts]
    if verify:
        digests = result['digests']
        assert len(digests)==20 and digests[:10]==digests[10:]
        return shape,digests
    marks = result['marks']
    assert 'digests' not in result
    retry, = [line.split() for line in lines if ' BBRETRY ' in line]
    assert 72<=float(retry[2])<73
    print(mode, 'retry time, recruits', *retry[2:])
    costs = {'sound setup':marks['sound-built']-marks['menu-built'],
             'menu build to coin':marks['coin-ready']-marks['menu-built'],
             'navigation to coin':marks['coin-ready']}
    for i, key in [(1,'first battle'),(4,'boss'),(5,'retry battle')]:
        costs[key+' play'] = int(tracks[i][1])/1000
        costs[key+' source'] = starts[i]['ms']
    return shape,retry[3],costs


root = Path(sys.argv[1])
a,b = [load(root/f'verified-{mode}.log',mode,False) for mode in ('stock','ready')]
assert a[:2]==b[:2]
print('ms, stock, ready, saved')
for key,value in a[2].items():
    candidate = b[2][key]
    print(key,round(value,1),round(candidate,1),round(value-candidate,1))
x,y = [load(root/f'channels-{mode}.log',mode,True) for mode in ('stock','ready')]
assert x==y
print('All 20 channel digests and source properties matched')
