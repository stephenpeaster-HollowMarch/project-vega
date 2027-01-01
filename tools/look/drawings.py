# THE LOOK CHECK, part 1 (Stephen's pick, January 1): every drawn animation of the heroines, drawing by drawing, exactly as
# the game lays them. It finds what he finds by eye: a planted boot that slides, a figure that floats or sinks into the road,
# a body that jumps, a part that is suddenly missing, a drawing that is softer or of another colour than its neighbours.
# drawings.py [clip ...]   prints every drawing, then the faults. Ends with 1 when there is one.
import json,sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage as nd
H=Path(__file__).resolve().parents[1]/'bridge3d'
# clip: what stands in the json, does she touch the road all the time
CLIPS={'vega_up':('up',True),'vega_fall':('fall',True),'vega_hop':('hop',False),'vega_run_right':('right',False),'vega_run_left':('left',False),'nyx_up':('up',True),'nyx_fall':('fall',True)}
# limits in parts of her whole height (one part in a hundred is six pixels of a sheet)
# (whoever lies on the road stretches toward us: for a low figure .08 instead of SINK)
SLIDE,FLOAT,SINK,JUMP,MASS,SOFT,TINT=.012,.014,.030,.16,.24,.45,14.0
def figures(name):
    who,clip=name.split('_')[0],name.split('_')[1]; sheet={'hop':'fall','run':'run'}.get(clip,clip); d=json.loads((H/f'{who}_{sheet}.json').read_text()); rows=[Image.open(H/f'{who}_{sheet}_{i}.png').convert('RGBA') for i in range(len(d['rows']))]; tall=d['tall']; out=[]
    W,G,X=1500,1000,750
    for x,y,w,h,ox,oy in d[CLIPS[name][0]]:
        i=max(k for k,(top,_) in enumerate(d['rows']) if y>=top); part=np.asarray(rows[i].crop((x,y-d['rows'][i][0],x+w,y-d['rows'][i][0]+h))); c=np.zeros((1200,W,4),'uint8'); a,b=round(G+oy),round(X+ox); c[a:a+h,b:b+w]=part; out.append(c)
    return out,tall,G
def soles(c,G,near): # the boots that stand: runs of columns whose lowest drawn point is at the road
    al=c[...,3]>150; low=np.where(al.any(0),al.shape[0]-1-al[::-1].argmax(0),0); dark=np.array([c[low[x],x,:3].max()<120 if low[x] else False for x in range(al.shape[1])]); on=(np.abs(low-G)<near)&dark; lab,n=nd.label(nd.binary_closing(on,iterations=3)); runs=[(np.nonzero(lab==k)[0][0],np.nonzero(lab==k)[0][-1]) for k in range(1,n+1) if (lab==k).sum()>18]
    # a boot that stands has its shaft above it, dark and upright: no glove, no cannon, no boot that lies on its side
    up=int(11*near); ink=al&(c[...,:3].max(2)<120); return [(a,b) for a,b in runs if b-a<up and ink[G-up:G,a:b].mean()>.45 and ink[G-up-int(3*near):G-up,a:b].mean()>.3]
def check(name):
    F,tall,G=figures(name); grounded=CLIPS[name][1]; bad=[]; near=.016*tall; rows=[]
    for c in F:
        al=c[...,3]>150; ys,xs=np.nonzero(al); grey=c[...,:3].mean(2); core=nd.binary_erosion(al,iterations=4); edge=np.abs(nd.gaussian_laplace(grey,1.0))[core].mean()
        rows.append(dict(high=(G-ys.min())/tall,low=(ys.max()-G)/tall,mass=al.sum()/tall**2,mid=(xs.mean(),ys.mean()),soft=edge,tint=c[core][:,:3].mean(0),soles=soles(c,G,near)))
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
            if grounded:
                for a in p['soles']:
                    for b in r['soles']:
                        over=min(a[1],b[1])-max(a[0],b[0]); wide=min(a[1]-a[0],b[1]-b[0])
                        if over>.5*wide and abs((a[1]-a[0])-(b[1]-b[0]))<.35*max(a[1]-a[0],b[1]-b[0]):
                            d=((b[0]+b[1])-(a[0]+a[1]))/2
                            if abs(d)>SLIDE*tall: bad.append((i,f"a standing boot slides {d:+.0f} pixels"))
    return rows,bad
if __name__=='__main__':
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
