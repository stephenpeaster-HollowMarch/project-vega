"""Separate Godot cache, first use and WebGL submission costs."""
from pathlib import Path
from statistics import median
import json
import sys

rows=[json.loads(line) for line in Path(sys.argv[1]).read_text().splitlines()]
sizes={'ash':(1536,1536),'flame':(1024,1792),'tongues':(1024,1024)}
assert ''.join(row[0][0] for row in rows)=='aftftatafatffattfa'
for name,(w,h) in sizes.items():
    samples=[]
    for key,width,height,memory,cold,warm,first,(calls,elapsed,sync,error) in rows:
        if key!=name:
            continue
        assert (width,height)==(w,h) and error==0
        call,=calls
        assert call[:3]==['texImage2D',w,h]
        assert memory>=w*h*4 and first>=cold>0 and elapsed>=0 and sync>=0
        samples.append((memory,cold/1000,warm/1000,call[3],first/1000,sync))
    assert len(samples)==6 and len({s[0] for s in samples})==1
    print(name,'bytes, cold ms, cached ms, submission ms, first draw ms, sync ms')
    for method in (min,median,max):
        print(method.__name__,*[round(method(col),2) for col in zip(*samples)])
print('total MiB',sum(row[3] for row in rows[:3])/1048576)
if len(sys.argv)>2:
    calls,elapsed,sync,error=json.loads(Path(sys.argv[2]).read_text())
    assert error==0 and elapsed>0
    for dimensions in sizes.values():
        assert any(c[0]=='texImage2D' and tuple(c[1:3])==dimensions for c in calls)
    print('bridge calls',len(calls),'largest submission',max(calls,key=lambda c:c[3]))
