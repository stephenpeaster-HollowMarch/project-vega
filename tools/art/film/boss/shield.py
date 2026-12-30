# The Dreadnought's energy shield, cut out with the tools of his sword films.
# shield.py cut <film> ...   then   shield.py bake <clip>
import sys,os,glob,json,cv2,numpy as np
from multiprocessing import Pool
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import finish,bake
D=finish.D
WIDE=.8 # he stands smaller in the films whose splinters need room
finish.LEAN=2.1
finish.SC.update(tbreak=WIDE,traise=WIDE,tmarch=WIDE)
bake.SRC.update(tguard=(1.,384,711),tup1=(1.,384,711),tup2=(1.,384,711),tbreak=(1/WIDE,384,675),traise=(1/WIDE,384,675),tmarch=(1/WIDE,384,675))
# The splinters fly free, so they are kept, and are gone before he stands open.
FADE=(34,56)
plain_key,plain_blade=finish.key,finish.blade
def key(f):
    p=f.split('/')[-2]; n=int(os.path.basename(f)[:3])
    a=cv2.imread(f).astype(np.float32); mx=np.maximum(a[...,0],a[...,2]); raw=1-np.clip((a[...,1]-mx-10)/120,0,1)
    o,al=plain_key(f)
    if p in ('tbreak','tup1','traise'):
        blue=np.clip((a[...,0]-a[...,2]-30)/40,0,1)*raw
        left=1-np.clip((n-FADE[0])/(FADE[1]-FADE[0]),0,1) if p=='tbreak' else 1
        loose=np.maximum(raw-al,0)*left
        h,w=al.shape; y,x=np.mgrid[0:h,0:w]; rim=np.clip(np.minimum.reduce([x,y,w-1-x,h-1-y])/26.,0,1) # nothing is cut by the edge
        far=np.clip(1-al*3,0,1)
        al=np.maximum(al,loose); al=al*np.where(blue>.3,rim,1)
        o=np.where((far*loose>.02)[...,None],np.clip(np.dstack([a[...,0],np.minimum(a[...,1],mx*1.02),a[...,2]])/np.maximum(raw[...,None],.4),0,255),o)
    return o,al
def blade(o,al,s): # the sword is on the left, the flash of the shield is no sword
    k=al.copy(); k[:,int(al.shape[1]*.47):]=0
    hot=k*(o[...,2]>235); b=plain_blade(o,hot,s)
    if b: # how wide it still is where the film ends, so the missing point gets its true length
        y,x=np.where((o.min(2)>205)&(hot>.9)); d=np.stack([x,y],1)-b['c']; t=d@b['ax']; q=np.abs(d@b['q']); lean=2.2*b['hw']*min(abs(b['q'][0]/max(abs(b['ax'][0]),.2)),2)
        for side,m in ((-1,t<b['t0']+lean+9),(1,t>b['t1']-lean-9)):
            band=m&((t>b['t0']+lean+3) if side<0 else (t<b['t1']-lean-3))&(q<b['hw']*1.6); b['w%d'%side]=float(np.percentile(q[band],97)) if band.sum()>3 else b['hw']
    return b
def full(b): return b['len']+25 # the point begins right where this film ends
finish.key=key; finish.blade=blade
run,still=bake.run,bake.still
OLD=bake.C['rise'][:len(run('p1',14,74,1.3)+run('p1',74,106,1)+still('p1',106,58))]
bake.C.update(
 # Shield first and fast, and behind it he gets up while the sword grows (Stephen).
 rise2=OLD+run('tup1',8,98,1.5)+run('tup2',4,106,1.0),
 guard=[('tguard',i) for i in range(106)],
 shatter=run('tbreak',10,58,1.0)+run('tbreak',58,106,2.2),
 lift=run('traise',0,104,2.8),
 drop=run('traise',90,0,7),
 march=[('tmarch',i) for i in range(106)])
if __name__=='__main__':
    what,names=sys.argv[1],sys.argv[2:]
    if what=='cut':
        with Pool(4) as Q:
            for p in names:
                F=sorted(glob.glob(D+f'f/{p}/*.png')); R=dict(Q.map(finish.one,[(p,i,f) for i,f in enumerate(F)])); good=[i for i,b in R.items() if b and not b['cut'] and b['thin']<.32]; L=[R[i]['len'] for i in good]; cut=[i for i,b in R.items() if b and b['cut']]
                J=[(p,i,f,R[i],full(R[i]) if R[i] and R[i]['cut'] else float(np.interp(i,good,L)) if good else 0) for i,f in enumerate(F)]; list(Q.imap(finish.write,J,chunksize=4)); print(p,'cut',len(cut),cut[:3],cut[-2:],'length',round(float(np.median(L)),1) if L else None,flush=True)
    if what=='bake':
        for n in names:
            J=bake.C[n]
            with Pool(3) as Z:
                b=np.array(Z.map(bake.bounds,sorted(set(J)))); L,T=b[:,0].min()-4,b[:,1].min()-4; X,B=b[:,2].max()+4,b[:,3].max()+4; Q=bake.Q; W=int(np.ceil((X-L)*Q/32)*32); H=int(np.ceil((B-T)*Q/32)*32)
                import subprocess
                w=subprocess.Popen(['ffmpeg','-y','-v','error','-f','rawvideo','-pix_fmt','bgr24','-s',f'{W}x{H+H//2}','-r','24','-i','-','-c:v','libtheora','-q:v','5','-g','24','-pix_fmt','yuv420p','-an',bake.OUT+f'sword_{n}.ogv'],stdin=subprocess.PIPE)
                for f in Z.imap(bake.frame,[(j,L,T,W,H) for j in J],chunksize=4): w.stdin.write(f)
                w.stdin.close(); w.wait()
            json.dump({'left':L/635,'top':-T/635,'wide':W/Q/635,'high':H/Q/635,'frames':len(J)},open(D+f'meta_{n}.json','w')); print(n,len(J),W,H,flush=True)
