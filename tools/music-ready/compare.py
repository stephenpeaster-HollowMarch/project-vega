"""Validate A2 against both controls. Only compare matched routes."""
from pathlib import Path
import json
import sys

root=Path(sys.argv[1])


def parse(label,mode):
    lines=(root/f'{label}-{mode}.log').read_text().splitlines()
    assert 'BBEND Retry' in lines and not any('ERROR' in s for s in lines)
    result,=[json.loads(s[9:]) for s in lines if s.startswith('BBRESULT ')]
    assert result['audio'][0]=='running'
    starts=result['starts']
    shape=[tuple(r[k] for k in ('name','frames','rate','channels','loop','loopStart','loopEnd')) for r in starts]
    tracks=[s.split() for s in lines if ' BBTRACK ' in s]
    names=[r[0] for r in shape]
    assert names==[s[2] for s in tracks]
    for i,t in enumerate(tracks):
        early=mode=='ready' or (mode=='paced' and t[2]!='menu')
        assert t[4]==str(early or t[2] in names[:i]).lower()
    if mode=='paced':
        slices=[s.split() for s in lines if ' BBSLICE ' in s]
        assert slices[-1][2]=='0' and int(slices[-1][0])<=int(tracks[names.index('boss')][0])
        times=sorted(int(s[3])/1000 for s in slices)
        print(label,'slices',len(times),'p50/p95/max ms',times[len(times)//2],times[int(len(times)*.95)],times[-1])
    if label=='channels':
        assert names==['menu','battle','boss','overdrive','well']*2
        assert len(result['digests'])==20
        return shape,result['digests']
    assert names==['menu','battle','overdrive','battle','boss','battle']
    retry,=[s.split() for s in lines if ' BBRETRY ' in s]
    assert 72<=float(retry[2])<73
    samples,=[json.loads(s[6:]) for s in lines if s.startswith('BBPSS ')]
    assert len(samples)>50
    frames=[json.loads(s) for s in (root/f'{label}-{mode}.jsonl').read_text().splitlines()]
    gaps=sorted((b[0]-a[0])/1000 for a,b in zip(frames,frames[1:]))
    marks=result['marks']
    print(mode,'setup/coin ms',round(marks['sound-built']-marks['menu-built'],1),round(marks['coin-ready'],1))
    print('samples',len(samples),'peak before battle / overall MiB',
          round(max(k for t,k in samples if t<int(tracks[1][0]))/1024,1),
          round(max(k for t,k in samples)/1024,1))
    print('frame gap p95/max ms',gaps[int(len(gaps)*.95)],gaps[-1])
    for i in (1,2,4,5):
        print(names[i],'play / source ms',int(tracks[i][3])/1000,round(starts[i]['ms'],1))
    return shape,retry[3]


for label in ['channels','peak']:
    ref=parse(label,'stock')
    for mode in ['ready','paced']:
        assert parse(label,mode)==ref
    print(label,'matched')
