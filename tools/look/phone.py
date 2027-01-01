# HIS PHONE IS THE JUDGE (Stephen's pick, January 1, 192). Every start and every frame of his fights travels from his own devices
# into the game's own database (collection "traces", see src/recorder.gd). This lays them beside the updates of docs/versions.md:
# phone.py <saved list of traces>...   one line for every update he has played: how many frames came late, how long the worst was.
import json,sys,re,base64,struct,statistics as st
from datetime import datetime,timedelta,timezone
from pathlib import Path
R=Path(__file__).resolve().parents[2]; WHAT={1:'overdrive',2:'brewing',4:'black hole',8:'blast',16:'boss',32:'sword',64:'aiming',128:'film',256:'gates'}
def updates():
    out=[]
    for l in (R/'docs/versions.md').read_text().split('\n'):
        m=re.match(r'## (December|January) (\d+), (\d+):(\d+) (AM|PM)',l)
        if m: mo,d,h,mi,ap=m.groups(); h=int(h)%12+(12 if ap=='PM' else 0); out.append(datetime(2026 if mo=='December' else 2027,12 if mo=='December' else 1,int(d),h,int(mi))+timedelta(hours=5)) # Eastern to UTC
    return sorted(out)
def rows(files):
    seen={}
    for f in files:
        for l in open(f):
            try: d=json.loads(l)
            except Exception: continue
            if isinstance(d,dict) and 'data' in d: seen[d['id']]=d['data']
    return seen
def main(files):
    V=updates(); table={}
    for i,d in rows(files).items():
        at=datetime.fromisoformat(d['at'].replace('Z','')); v=max([u for u in V if u<=at] or [V[0]]); dev=d.get('device') or {}; who='phone' if re.search('Android|iPhone',dev.get('agent','')) else 'PC'
        t=table.setdefault((v,who),{'gaps':[],'by':{},'starts':[]})
        if d.get('kind')=='start': t['starts'].append(dict((m[0],m[1]) for m in d.get('marks',[])).get('drawn')); continue
        if d.get('kind')!='fight' or not d.get('frames'): continue
        raw=base64.b64decode(d['frames']); g=[x[0]/100 for x in struct.iter_unpack('<HHH',raw[:len(raw)//6*6])]; marks=d.get('marks') or [[0,0,0]]
        for k,(a,w,_) in enumerate(marks):
            b=marks[k+1][0] if k+1<len(marks) else len(g); 
            if int(w)&128: continue # a film has 24 pictures a second of its own and the game draws nothing under it: no frame is late there
            t['gaps']+=g[int(a):int(b)]; name='+'.join(n for bit,n in WHAT.items() if int(w)&bit) or 'wave'; t['by'].setdefault(name,[]).extend(g[int(a):int(b)])
    for (v,who),t in sorted(table.items()):
        g=sorted(t['gaps']); when=(v-timedelta(hours=5)).strftime('%b %-d, %-I:%M %p'); s=[x for x in t['starts'] if x]
        if not g: print(f"{when:18s} {who:5s} no fight, {len(t['starts'])} starts"); continue
        late=100*sum(x>33 for x in g)/len(g); worst=sorted(((100*sum(x>33 for x in q)/len(q),n,len(q)) for n,q in t['by'].items() if len(q)>240),reverse=True)[:2]
        print(f"{when:18s} {who:5s} {len(g)/60/60:5.1f} min  {1000/st.mean(g):4.0f} fps  late {late:4.1f} %  1 in 1000 slower than {g[int(len(g)*.999)]:4.0f} ms  start {st.median(s)/1000 if s else 0:4.1f} s  worst: "+', '.join(f'{n} {p:.0f} %' for p,n,_ in worst))
if __name__=='__main__': main(sys.argv[1:])
