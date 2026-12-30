"""Check matched pilot routes before comparing the two Web exports."""
import json
from pathlib import Path
from statistics import mean
import sys

root = Path(sys.argv[1])


def read(name):
    lines = (root / (name+'.log')).read_text().splitlines()
    assert not any('ERROR' in s for s in lines)
    result, = [json.loads(s[9:]) for s in lines if s.startswith('BBRESULT ')]
    assert result['audio'][0] == 'running'
    return result, lines


def compare(mode):
    early = [read(mode+str(i))[0] for i in (1, 2)]
    movement = [r['marks']['moved'] for r in early]
    print(mode, 'navigation to movement ms', *map(round, movement), 'mean', round(mean(movement)))
    result, lines = read(mode)
    assert all(r['bytes'] == result['bytes'] for r in early)
    assert any(s.endswith('BBEND Bridge secured') for s in lines)
    print('initial PCK bytes', result['bytes'])
    samples = result['pss']
    assert len(samples) > 300
    print('peak PSS MiB', round(max(s[1] for s in samples)/1024,1), 'samples', len(samples))
    frames = [json.loads(s) for s in (root / (mode+'.jsonl')).read_text().splitlines()]
    assert frames[0][1] == 0 and frames[-1][1] == 2
    gaps = []
    route = []
    for a,b in zip(frames,frames[1:]):
        dt = b[0]-a[0]
        assert dt == sum(b[6:9]) and dt > 0
        gaps.append((dt/1000,b[1],b[2]))
        if a[1] != b[1]:
            route.append((b[1],round(b[2]*60),b[5]))
            print('wave',b[1]+1,'entry gap ms',dt/1000,'script ms',b[7]/1000)
    assert len(route) == 2
    route.append(('end',round(frames[-1][2]*60),frames[-1][5]))
    print('route', route)
    for wave in [None,0,1,2]:
        times = sorted(g for g,w,t in gaps if wave is None or w==wave)
        print('all' if wave is None else wave+1, 'p50 p95 max ms',
              times[len(times)//2],times[int(len(times)*.95)],times[-1], 'over 1s',sum(v>1000 for v in times))
    print('worst gaps (ms, game s)',[(g,round(t,2)) for g,w,t in sorted(gaps,reverse=True)[:5]])
    tracks = [s.split() for s in lines if ' BBTRACK ' in s]
    assert [s[2] for s in tracks] == [s['name'] for s in result['starts']]
    if mode == 'combined':
        assert all(t[4]=='true' for t in tracks if t[2]!='menu')
        for i in [1,2]:
            def stamp(key):
                t, = [int(s.split()[0]) for s in lines if f' {key} {i}' in s and s.split()[2]==str(i)]
                return t
            print('wave',i+1,'ready lead ms',stamp('BBGATE')-stamp('BBFETCH'),
                  'gate duration ms',stamp('BBDONE')-stamp('BBGATE'))
    for name in ['battle','overdrive','boss']:
        i = next(j for j,t in enumerate(tracks) if t[2]==name)
        print(name,'first play/source ms',int(tracks[i][3])/1000,round(result['starts'][i]['ms'],1))
    shape = [(s['name'],s['frames'],s['rate'],s['channels'],s['loop'],s['loopStart'],s['loopEnd'])
             for s in result['starts']]
    return route,shape


stock = compare('stock')
combined = compare('combined')
assert stock == combined
print('Matched route and audio source sequence')
