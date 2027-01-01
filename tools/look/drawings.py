# THE LOOK CHECK, part 1 (Stephen's pick, January 1): every drawn animation of the heroines, drawing by drawing, exactly as
# the game lays them. It finds what he finds by eye: a planted boot that slides, a figure that floats or sinks into the road,
# a body that jumps, a part that is suddenly missing, a drawing that is softer or of another colour than its neighbours.
# drawings.py [clip ...]   prints every drawing, then the faults. Ends with 1 when there is one.
# drawings.py --prove      plants one fault of every kind and checks that each is found: a check that cannot fail is none.
import json,sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage as nd
H=Path(__file__).resolve().parents[1]/'bridge3d'
# clip: what stands in the json, does she touch the road all the time
CLIPS={'vega_up':('up',True),'vega_fall':('fall',True),'vega_hop':('hop',False),'vega_run_right':('right',False),'vega_run_left':('left',False),'nyx_up':('up',True),'nyx_fall':('fall',True),'nyx_run':('run',False),'nyx_hop':('hop',False)}
# limits in parts of her whole height (one part in a hundred is six pixels of a sheet)
# (whoever lies on the road stretches toward us: for a low figure .08 instead of SINK)
SLIDE,FLOAT,SINK,JUMP,MASS,SOFT,TINT=.012,.014,.030,.16,.24,.45,14.0
def figures(name):
    who,clip=name.split('_')[0],name.split('_')[1]; sheet={'hop':'fall' if who=='vega' else 'hop','run':'run'}.get(clip,clip); d=json.loads((H/f'{who}_{sheet}.json').read_text()); rows=[Image.open(H/f'{who}_{sheet}_{i}.png').convert('RGBA') for i in range(len(d['rows']))]; tall=d['tall']; out=[]
    W,G,X=1500,1000,750
    for x,y,w,h,ox,oy in d[CLIPS[name][0]]:
        i=max(k for k,(top,_) in enumerate(d['rows']) if y>=top); part=np.asarray(rows[i].crop((x,y-d['rows'][i][0],x+w,y-d['rows'][i][0]+h))); c=np.zeros((1200,W,4),'uint8'); a,b=round(G+oy),round(X+ox); c[a:a+h,b:b+w]=part; out.append(c)
    return out,tall,G
def soles(c,G,near): # the boots that stand: runs of columns whose lowest drawn point is at the road
    al=c[...,3]>150; low=np.where(al.any(0),al.shape[0]-1-al[::-1].argmax(0),0); dark=np.array([c[low[x],x,:3].max()<120 if low[x] else False for x in range(al.shape[1])]); on=(np.abs(low-G)<near)&dark; lab,n=nd.label(nd.binary_closing(on,iterations=3)); runs=[(np.nonzero(lab==k)[0][0],np.nonzero(lab==k)[0][-1]) for k in range(1,n+1) if (lab==k).sum()>18]
    # a boot that stands has its shaft above it, dark and upright: no glove, no cannon, no boot that lies on its side
    up=int(11*near); ink=al&(c[...,:3].max(2)<120); return [(a,b) for a,b in runs if b-a<up and ink[G-up:G,a:b].mean()>.45 and ink[G-up-int(3*near):G-up,a:b].mean()>.3]
# Her hair: a ponytail or a braid that is gone from one drawing to the next (found by a fresh reviewer, January 1)
HAIR=.50
def hair(c,name,tall):
    r,g,b=(c[...,i].astype(int) for i in range(3)); al=c[...,3]>150
    m=al&(np.minimum(np.minimum(r,g),b)>140)&(abs(r-b)<45) if name.startswith('vega') else al&(b>g*1.3)&(r>g*1.05)&(g<125)
    ys=np.nonzero(nd.binary_opening(m,iterations=2).any(1))[0]
    if not len(ys): return 0.0
    m[int(ys[0]+.34*tall):]=False; lab,n=nd.label(m); size=nd.sum(m,lab,range(n+1)); return float(size[size>.00012*tall*tall].sum())/tall**2
def check(name,plant=None):
    F,tall,G=figures(name)
    if plant: F=plant(F,tall,G)
    grounded=CLIPS[name][1]; bad=[]; near=.016*tall; rows=[]
    for c in F:
        al=c[...,3]>150; ys,xs=np.nonzero(al); grey=c[...,:3].mean(2); core=nd.binary_erosion(al,iterations=4); edge=np.abs(nd.gaussian_laplace(grey,1.0))[core].mean()
        rows.append(dict(high=(G-ys.min())/tall,low=(ys.max()-G)/tall,mass=al.sum()/tall**2,mid=(xs.mean(),ys.mean()),soft=edge,tint=c[core][:,:3].mean(0),hair=hair(c,name,tall),soles=soles(c,G,near)))
    for i,r in enumerate(rows):
        if grounded and r['low']<-FLOAT: bad.append((i,f"floats {-r['low']*tall:.0f} pixels above the road"))
        if grounded and r['low']>(SINK if r['high']>.45 else .08): bad.append((i,f"sinks {r['low']*tall:.0f} pixels into the road"))
        if i:
            p=rows[i-1]; go=np.hypot(r['mid'][0]-p['mid'][0],r['mid'][1]-p['mid'][1])/tall
            if go>JUMP: bad.append((i,f"the whole figure jumps by {go*100:.0f} % of her height"))
            m=r['mass']/p['mass']-1
            if abs(m)>MASS: bad.append((i,f"{'more' if m>0 else 'less'} of her than before: {m*100:+.0f} %, is a part missing or new?"))
            s=r['soft']/p['soft']-1
            if abs(s)>SOFT: bad.append((i,f"{'sharper' if s>0 else 'softer'} than the drawing before by {abs(s)*100:.0f} %"))
            t=float(np.abs(r['tint']-p['tint']).max())
            if t>TINT: bad.append((i,f"another colour than before (by {t:.0f} of 255)"))
            if min(p['hair'],r['hair'])<HAIR*max(p['hair'],r['hair']): bad.append((i,f"her hair: {p['hair']*1000:.1f} before, {r['hair']*1000:.1f} now (thousandths of her height squared), is a ponytail or the braid gone?"))
            if grounded:
                for a in p['soles']:
                    for b in r['soles']:
                        over=min(a[1],b[1])-max(a[0],b[0]); wide=min(a[1]-a[0],b[1]-b[0])
                        if over>.5*wide and abs((a[1]-a[0])-(b[1]-b[0]))<.35*max(a[1]-a[0],b[1]-b[0]):
                            d=((b[0]+b[1])-(a[0]+a[1]))/2
                            if abs(d)>SLIDE*tall: bad.append((i,f"a standing boot slides {d:+.0f} pixels"))
    return rows,bad
def prove():
    def move(x,y): return lambda c,t: np.roll(c,(round(y*t),round(x*t)),(0,1))
    def cut(c,t): c=c.copy(); ys=np.nonzero((c[...,3]>150).any(1))[0]; c[ys[0]:ys[0]+round(.45*t)]=0; return c
    def soft(c,t): return np.dstack([nd.gaussian_filter(c[...,k],(2.2,2.2)) for k in range(4)])
    def blue(c,t): c=c.astype(int); c[...,2]+=40; return np.clip(c,0,255).astype('uint8')
    def bald(c,t):
        c=c.copy(); ys=np.nonzero((c[...,3]>150).any(1))[0]; part=c[ys[0]:ys[0]+round(.2*t)]; r,g,b=(part[...,i].astype(int) for i in range(3)); part[(np.minimum(np.minimum(r,g),b)>120)]=0; return c
    kinds={'slides':(move(.03,0),'boot slides'),'floats':(move(0,-.04),'floats'),'sinks':(move(0,.05),'sinks'),'jumps':(move(.25,0),'jumps'),'missing part':(cut,'less of her'),'soft':(soft,'softer'),'colour':(blue,'another colour'),'hair':(bald,'her hair')}; fine=True
    for k,(f,word) in kinds.items():
        at=34; planted=lambda F,t,G: [f(F[at],t) if i==at else F[i] for i in range(at-1,at+2)] # only it and its neighbours, or this takes a minute
        seen=any(i in (1,2) and word in w for i,w in check('vega_up',planted)[1]); fine&=seen; print(f"planted '{k}' in drawing {at+1}: {'found' if seen else 'NOT FOUND'}")
    return fine
if __name__=='__main__':
    if '--prove' in sys.argv: sys.exit(0 if prove() else 1)
    talk='-v' in sys.argv; names=[a for a in sys.argv[1:] if a!='-v'] or list(CLIPS); faults=0
    from multiprocessing import Pool
    with Pool(3) as pool: R=pool.map(check,names)
    for n,(rows,bad) in zip(names,R):
        print(f'{n}: {len(rows)} drawings, {len(bad)} to look at')
        if talk:
            for i,r in enumerate(rows): print(f"   {i+1:2d} low {r['low']*100:+.1f} mass {r['mass']:.3f} middle {r['mid'][0]:.0f},{r['mid'][1]:.0f} sharp {r['soft']:.1f} soles {[(int(a),int(b)) for a,b in r['soles']]}")
        for i,w in bad: print(f'   drawing {i+1}: {w}')
        faults+=len(bad)
    sys.exit(1 if faults else 0)
