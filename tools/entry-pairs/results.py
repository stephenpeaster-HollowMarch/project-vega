"""Compare each wave transition through the first advancing draw."""
from contextlib import redirect_stdout
from io import StringIO
import json
from pathlib import Path
from statistics import median
import sys

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'music-ready'))
from boundary_report import measure


def read(base, name):
    with redirect_stdout(StringIO()):
        route=measure(base,name)
    lines=(base/(name+'.log')).read_text().splitlines()
    frames=[json.loads(s) for s in (base/(name+'.jsonl')).read_text().splitlines()]
    audio=name=='audio'
    assert sum(' BBSLICE ' in s for s in lines)==(163 if audio else 0)
    assert sum(' BBFETCH ' in s for s in lines)==(0 if audio else 2)
    assert sum(' BBSTEP ' in s for s in lines)==(0 if audio else 6)
    assert next(s for s in lines if ' BBTRACK boss ' in s).endswith('true' if audio else 'false')
    pauses=[]
    for wave in (1,2):
        i=next(i for i,f in enumerate(frames) if f[1]==wave)
        j=next(j for j in range(i+1,len(frames)) if frames[j][2]>frames[i][2])
        assert frames[i][16] and all(f[5]==frames[i][5] for f in frames[i:j])
        gaps=[sum(f[6:9])/1000 for f in frames[i:j+1]]
        if not audio:
            gate,=[int(s.split()[0]) for s in lines if s.endswith(f'BBGATE {wave} true')]
            ready,=[int(s.split()[0]) for s in lines if f' BBFETCH {wave} ' in s]
            assert ready<gate
            steps=[s.split() for s in lines if f' BBSTEP {wave} ' in s]
            assert [int(s[3]) for s in steps]==[0,1,2]
            assert all(int(s[5])>0 for s in steps)
        components=[sum(f[k] for f in frames[i:j+1])/1000 for k in (6,7,8)]
        print('  W',wave+1,'between/script/draw ms',components)
        pauses.append((gaps[0],max(gaps[:-1]),(frames[j][0]-frames[i-1][0])/1000))
    return route,pauses


def compare(root):
    reference=None
    values={'audio':[],'pack':[]}
    for n in '123':
        for name in values:
            route,pauses=read(root/n,name)
            if reference is None: reference=route
            assert reference==route
            for wave,row in enumerate(pauses,2):
                print(n,name,wave,*row)
                values[name].append(row)
    print('Matched',reference[0])
    for name,rows in values.items():
        print(name,'median',*[median(v) for v in zip(*rows)],'max',*[max(v) for v in zip(*rows)])
    print('median paired change (pack minus audio)',
          median(p[2]-a[2] for p,a in zip(values['pack'],values['audio'])))


if __name__=='__main__':
    compare(Path(sys.argv[1]))
