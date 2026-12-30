"""Compare matching active-combat and knockout samples across the paired campaigns."""
from pathlib import Path
from statistics import mean, median
import sys
import json
from contextlib import redirect_stdout
from io import StringIO
from boundary_report import measure


def p95(values):
    ordered=sorted(values)
    return ordered[int(len(ordered)*.95)]


def summary(root,name):
    log=(root/(name+'.log')).read_text().splitlines()
    frames=[json.loads(s) for s in (root/(name+'.jsonl')).read_text().splitlines()]
    result,=[json.loads(s[9:]) for s in log if s.startswith('BBRESULT ')]
    metrics={'peak MiB':max(v for t,v in result['pss'])/1024,
             'all p95':p95(sum(f[6:9]) for f in frames[1:])/1000}
    # Keep advancing simulation samples with a live crowd or active boss.
    combat=[f for f in frames if f[11]>0 and not f[16] and (f[3] or f[4]>0)]
    for label,rows in [('fight',combat),('opening',[f for f in combat if f[2]<30]),
                       ('later',[f for f in combat if f[1]>0])]:
        metrics[label+' p95']=p95(sum(f[6:9]) for f in rows)/1000
        for key,index in [('between',6),('script',7),('draw',8),('ticks',9),('sync',10)]:
            metrics[label+' '+key]=p95(f[index] for f in rows)/1000
        metrics[label+' other']=p95(f[7]-f[9]-f[10] for f in rows)/1000
    # Unlike marginal percentiles these use the same slow frames for every
    # component, so their means can be added to recover the mean slow gap.
    slow=sorted(combat,key=lambda f:sum(f[6:9]),reverse=True)[:max(1,len(combat)//20)]
    metrics['tail gap']=mean(sum(f[6:9]) for f in slow)/1000
    for key,index in [('between',6),('script',7),('draw',8)]:
        metrics['tail '+key]=mean(f[index] for f in slow)/1000
    metrics['combat draws']=mean(f[13] for f in combat)
    for wave in (1,2):
        i=next(i for i,f in enumerate(frames) if f[1]==wave)
        end=next(j for j in range(i+1,len(frames)) if frames[j][2]>frames[i][2])
        key='W'+str(wave+1)
        metrics[key+' entry']=sum(frames[i][6:9])/1000
        metrics[key+' worst']=max(sum(f[6:9]) for f in frames[i:end])/1000
        metrics[key+' resume']=(frames[end][0]-frames[i-1][0])/1000
        if name=='retained':
            steps=[list(map(int,s.split()[3:])) for s in log if f' BBSTEP {wave} ' in s]
            # Gate draw stamps are absolute, while the frame log is relative.
            for index,stamp,hold,work in steps:
                assert stamp-steps[0][1]==frames[i+index-1][0]-frames[i-1][0]
                assert work<=frames[i+index][7]
            row=frames[i+1]
            print(root.name,key,'construction frame between/script/draw, nested model ms',
                  *[v/1000 for v in row[6:9]],steps[1][3]/1000)
    if name=='retained':
        times=[int(s.split()[3])/1000 for s in log if ' BBSLICE ' in s]
        assert len(times)==163
        def stamp(prefix):
            t,=[int(s.split()[0]) for s in log if s.split(' ',1)[-1].startswith(prefix)]
            return t
        print(root.name,'seconds from playing to fetch/decode',
              (stamp('BBFETCH 1 ')-stamp('BBMARK playing'))/1000,
              (stamp('BBSLICE 0 ')-stamp('BBMARK playing'))/1000,
              'wave 3 fetch to first W2 battle request s',
              (min(int(s.split()[0]) for s in log if ' BBREQUEST battle' in s
                   and int(s.split()[0])>stamp('BBDONE 1'))-stamp('BBFETCH 2 '))/1000)
        print(root.name,'boss slices median/p95/max ms',median(times),p95(times),max(times))
    return metrics


def compare(paths):
    reference=None
    data={'stock':[],'retained':[]}
    for root in paths:
        for name in data:
            with redirect_stdout(StringIO()):
                route=measure(root,name)
            if reference is None: reference=route
            assert reference==route
            data[name].append(summary(root,name))
    print('Matched',reference[0])
    for key in data['stock'][0]:
        a,b=([row[key] for row in group] for group in data.values())
        print(key, *[round(v,1) for v in a], '/', *[round(v,1) for v in b],
              'median pair delta',round(median(y-x for x,y in zip(a,b)),1))


if __name__=='__main__':
    compare([Path(p) for p in sys.argv[1:]])
