"""Validate resource reuse and align warm-up work to the next frame gap."""
from pathlib import Path
import json
import sys

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'pack-scheduling'))
from report import trial

root=Path(sys.argv[1])
states={}
reference=None
for label in ('warm1','cold1','cold2','warm2'):
    shape=trial(root,label,states)
    if reference is None:
        reference=shape
    assert shape==reference
    frames=[json.loads(s) for s in (root/(label+'.jsonl')).read_text().splitlines()]
    lines=(root/(label+'.log')).read_text().splitlines()
    steps=[s.split() for s in lines if ' BBWARM ' in s]
    warm=label.startswith('warm')
    assert [int(s[2]) for s in steps]==(list(range(5)) if warm else [])
    assert sum(' BBREUSE true' in s for s in lines)==int(warm)
    assert sum(' BBCOPY 1 ' in s for s in lines)==1
    assert sum(' BBFETCH 1 ' in s for s in lines)==1
    print('gate work ms', [int(s.split()[-1])/1000 for s in lines if ' BBSTEP 1 ' in s])
    for _,_,step,t,work,threads in steps:
        i,=[i for i,f in enumerate(frames) if f[1]==0 and abs(f[2]-float(t))<.00001]
        row=frames[i+1]
        print(step,t, 'work, next gap, between ms',int(work)/1000,sum(row[6:9])/1000,row[6]/1000,threads)
