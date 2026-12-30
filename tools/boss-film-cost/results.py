"""Validate every player, report texture and process memory separately."""
from pathlib import Path
from statistics import median
import json
import subprocess
import sys

root=Path(sys.argv[1])
plain='rise wait chop sweep charge'.split()
shield='rise2 guard march chop sweep charge wait lift drop shatter'.split()
clips=json.loads((root/'stage/sword.json').read_text())
sizes={}
for key in sorted(set(plain+shield)):
    path=root/'stage'/f'sword_{key}.ogv'
    fields=subprocess.check_output(['ffprobe','-v','error','-select_streams','v:0',
        '-show_entries','stream=width,height,duration','-of','csv=p=0',path],text=True)
    w,h,d=fields.strip().split(',')
    assert abs(float(d)*24-clips[key]['frames'])<.1
    sizes[key]=(int(w),int(h),path.stat().st_size)

for mode,order in [('plain',plain),('shield',shield)]:
    print(mode,'total bytes',sum(sizes[key][2] for key in order))
    for n in (1,2):
        rows=[json.loads(line) for line in (root/f'{mode}{n}.jsonl').read_text().splitlines()]
        _,pss,samples=rows.pop()
        assert pss=='pss'
        marks={kind:(stamp,mem) for stamp,kind,mem,*_ in rows}
        base=marks['base'][1]
        assert [r[1] for r in rows]==['base']+['prepare']*len(order)+['loaded']+['ready','stop']*len(order)+['held','released','end']
        prep=[r for r in rows if r[1]=='prepare']
        ready=[r for r in rows if r[1]=='ready']
        stops=[r for r in rows if r[1]=='stop']
        last=base
        for key,p,r,s in zip(order,prep,ready,stops):
            assert p[3]==r[3]==s[3]==key and tuple(r[6:])==sizes[key][:2]
            assert r[5]>=r[4]>=0 and p[4]>0 and s[0]>r[0]
            assert abs((s[0]-r[0]+r[5]/1000)/1000-clips[key]['frames']/24)<1.5
            print(key,'prepare/play/ready ms, incremental MiB',p[4]/1000,r[4]/1000,r[5]/1000,round((p[2]-last)/2**20,2))
            last=p[2]
        peak=max([r[2] for r in rows]+[s[4] for s in stops])
        print(mode,n,'texture loaded/peak/held/end MiB',
              *[round((v-base)/2**20,2) for v in (marks['loaded'][1],peak,marks['held'][1],marks['end'][1])])
        def period(a,b):
            return [v/1024 for t,v in samples if marks[a][0]<=t<marks[b][0]]
        initial=median([v/1024 for t,v in samples if marks['base'][0]<=t<prep[0][0]])
        print('browser PSS baseline, peak and released MiB',round(initial,1),
              round(max(period('base','end')),1),round(median(period('released','end')),1))
