"""Check the draw workload and compare within each balanced block."""
import json
from pathlib import Path
from statistics import median
import sys

rows=[json.loads(s) for s in Path(sys.argv[1]).read_text().splitlines()]
assert ''.join(r[0] for r in rows)==''.join(('fnx','nxf','xfn','xnf','nfx','fxn'))
times={k:[] for k in 'fnx'}
for key in times:
    subset=[r for r in rows if r[0]==key]
    for mode,gaps,calls,tris,digest,w,h,count in subset:
        assert len(gaps)==12 and min(gaps)>0 and count==2048
        times[key].append(median(gaps)/1000)
    print(key,'median ms',round(median(times[key]),2),'blocks',[round(t,2) for t in times[key]],
          'render checks',set(tuple(r[2:7]) for r in subset))
for i in range(0,18,3):
    f,n,x=sorted(rows[i:i+3],key=lambda r:r[0])
    assert f[2]==n[2]==x[2]+1
    assert f[3]-n[3]==n[3]-x[3]==4096
    assert f[5:]==n[5:]==x[5:]
for key in 'xn':
    diffs=[a-b for a,b in zip(times['f'],times[key])]
    print('full minus',key,'median ms',round(median(diffs),2),'positive blocks',sum(d>0 for d in diffs))
if len(sys.argv)>2:
    checks=[json.loads(s) for s in Path(sys.argv[2]).read_text().splitlines()]
    assert [(r,m,count) for r,m,_,count in checks]==[(r,m,2048) for r in (220,300,380,460,540) for m in 'nx']
    for mode in 'nx':
        print(mode,'different pixel buffers at rows',[r for r,m,equal,_ in checks if m==mode and not equal])
