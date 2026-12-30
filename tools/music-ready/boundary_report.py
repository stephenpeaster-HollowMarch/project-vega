"""Compare full runs in both orders, plus the distributed knockout probe."""
from pathlib import Path
import json
import sys


def measure(base, name):
    lines = (base / (name+'.log')).read_text().splitlines()
    assert any(s.endswith('BBEND Bridge secured') for s in lines)
    assert not any('ERROR' in s for s in lines)
    result, = [json.loads(s[9:]) for s in lines if s.startswith('BBRESULT ')]
    assert result['audio'][0] == 'running' and len(result['pss']) > 300
    frames = [json.loads(s) for s in (base / (name+'.jsonl')).read_text().splitlines()]
    assert frames[0][1] == 0 and frames[-1][1] == 2
    gaps = []
    route = []
    print(base.name, name)
    for i in range(1,len(frames)):
        prev,frame = frames[i-1],frames[i]
        dt = frame[0]-prev[0]
        assert dt == sum(frame[6:9]) and dt > 0
        gaps.append(dt/1000)
        if prev[1] == frame[1]:
            continue
        wave = frame[1]
        route.append((wave,round(frame[2]*60),frame[5]))
        resume = next(j for j in range(i+1,len(frames)) if frames[j][2]>frame[2])
        frozen = frames[i:resume]
        assert frozen[0][16] and all(f[5]==frame[5] for f in frozen)
        elapsed = (frames[resume][0]-prev[0])/1000
        worst = max(sum(f[6:9]) for f in frozen)/1000
        script = max(f[7] for f in frozen)/1000
        print('wave',wave+1,'entry/worst/script/through resume ms',dt/1000,worst,script,elapsed)
        if name in ('staggered','retained'):
            steps=[list(map(int,line.split()[3:])) for line in lines if f' BBSTEP {wave} ' in line]
            assert [row[0] for row in steps]==[0,1,2]
            assert steps[0][1]<steps[1][1]<steps[2][1]
            assert all(row[2]>0 for row in steps)
            assert len(frozen)>=3
            print('work ms',[row[3]/1000 for row in steps],'remaining hold ticks',[row[2] for row in steps])
    assert len(route)==2
    route.append(('end',round(frames[-1][2]*60),frames[-1][5]))
    near=max((sum(f[6:9]),f) for f in frames if 179<=f[2]<181)[1]
    print('179-181s worst gap, between/script/draw ms',sum(near[6:9])/1000,[v/1000 for v in near[6:9]])
    print('p95 ms',sorted(gaps)[int(.95*len(gaps))],'peak PSS MiB',round(max(v for t,v in result['pss'])/1024,1))
    shape=[tuple(s[k] for k in ('name','frames','rate','channels','loop','loopStart','loopEnd'))
           for s in result['starts']]
    assert shape and [s[0] for s in shape]==[s.split()[2] for s in lines if ' BBTRACK ' in s]
    return route,shape


if __name__=='__main__':
    first,second=map(Path,sys.argv[1:])
    reference=measure(first,'combined')
    for base,name in [(first,'stock'),(second,'stock'),(second,'combined'),(second,'staggered'),(second,'retained')]:
        assert measure(base,name)==reference
    print('Matched wave ticks, recruit counts and audio sources',reference[0])
