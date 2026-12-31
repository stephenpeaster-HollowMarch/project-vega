"""He is thrown back by the lost shield and kneels, then he gets up (Stephen, December 31, number 170). The drawings are
the last ones of the approved duel film (film_duel_charge, 11.0 s on, art/film/kneel), cut out, lined up on his planted
foot and made twice as large; the way up is the end of his film "sbreak". kneel.py -> work/done_hd/kneel/NNN.png"""
import sys,os,cv2,numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import bake,hd
D=bake.D; W=D+'kneel/'; OUT=D+'done_hd/kneel/'; SIZE=.78; FOOT=(435,945); P,FX,FY=bake.P,384,711
AL=np.load(W+'al.npy',allow_pickle=True).item()
# What the cut left of the tunnel and the road behind him, in film pixels.
AWAY={'026':[[(229,358),(238,318),(263,346),(264,352),(262,385),(248,400),(243,425),(236,425),(225,400),(223,380)],[(165,365),(210,355),(228,358),(214,376),(211,386),(202,395),(196,413),(180,409),(160,405)],
  [(441,328),(428,322),(426,358),(432,370),(441,391),(450,382),(455,368),(453,350)],[(422,312),(478,312),(478,350),(455,333),(441,326),(428,326)]],
 '014':[[(316,400),(322,408),(341,424),(351,438),(357,438),(366,420),(379,405),(379,394),(316,394)],[(415,398),(435,398),(432,428),(420,428)]],
 '012':[[(323,384),(358,420),(361,428),(366,427),(373,410),(386,400),(386,392),(325,380)]],
 '010':[[(326,382),(340,400),(357,420),(360,428),(365,427),(375,410),(385,402),(398,401),(398,386),(330,384)]]}
def clean(k):
    x=cv2.imread(W+'cut_%s.png'%k,-1).astype(np.float32); a=x[...,3]/255
    for p in AWAY.get(k,[]):
        m=np.zeros(a.shape,np.float32); cv2.fillPoly(m,[np.int32(p)],1); a*=1-cv2.GaussianBlur(m,(0,0),.7)
    if k!='026': # light road beside the knee
        lo,hi=x[...,:3].min(2),x[...,:3].max(2); m=((lo>125)&(hi-lo<55)&(a>.1)).astype(np.uint8); m[:690]=0; m[:,345:]=0; m[830:]=0
        n,lab,st,_=cv2.connectedComponentsWithStats(m); m=np.isin(lab,[i for i in range(1,n) if st[i,4]>90]).astype(np.uint8); a*=1-cv2.GaussianBlur(cv2.dilate(m,np.ones((7,7),np.uint8)).astype(np.float32),(0,0),1)
        y=np.arange(a.shape[0],dtype=np.float32)[:,None]; knee=np.zeros(a.shape,np.float32); knee[:,170:345]=1; low={'014':800,'012':795,'010':795,'008':790,'006':780}[k]; a*=1-knee*np.clip((y-low+45)/40,0,1)
    core=cv2.morphologyEx((a>.5).astype(np.uint8),cv2.MORPH_OPEN,np.ones((4,4),np.uint8)); n,lab,st,_=cv2.connectedComponentsWithStats(core); core=np.isin(lab,[i for i in range(1,n) if st[i,4]>500]).astype(np.uint8); a*=cv2.GaussianBlur(cv2.dilate(core,np.ones((7,7),np.uint8)).astype(np.float32),(0,0),1.2).clip(0,.5)*2
    return x[...,:3],a.clip(0,1)
def big(k):
    rgb,a=clean(k); rgb=hd.grow(bake.fill(rgb,np.where(a>.95,1,0).astype(np.float32))); al=hd.grow(np.repeat(a[...,None]*255,3,axis=2)).mean(2)/255
    return np.dstack([rgb,np.clip((al-.06)/.88,0,1)])
SIDE=1168*2
def put(x,k):
    M=AL[k]; off=np.array([P+FX-FOOT[0]*SIZE,P+FY-FOOT[1]*SIZE]); N=np.float32(np.hstack([M[:,:2]*SIZE,(2*(M[:,2]*SIZE+off))[:,None]])); q=x.copy(); q[...,:3]*=q[...,3:]
    return cv2.warpAffine(q,N,(SIDE,SIDE),flags=cv2.INTER_AREA)
def on(a,b): return a+b*(1-a[...,3:]) # a over b, colours already times alpha
def save(q,n):
    a=q[...,3:]; rgb=q[...,:3]/np.maximum(a,.004); cv2.imwrite(OUT+'%03d.png'%n,np.dstack([rgb,a*255]).clip(0,255).astype(np.uint8))
def breath(q,n,strong=0.):
    lift=2*(3.2*np.sin(n/24*2*np.pi/1.5-1.2)-3.2); y,x=np.mgrid[0:SIDE,0:SIDE].astype(np.float32); foot=2*(P+FY); h=np.clip((foot-2*110-y)/(2*300),0,1); h=h*h*(3-2*h)
    r=np.random.default_rng(n); sx,sy=r.uniform(-1,1,2)*2*2.4*strong
    return cv2.remap(q,np.float32(x+sx*h),np.float32(y+lift*h+sy*h),cv2.INTER_LINEAR)
if __name__=='__main__':
    os.makedirs(OUT,exist_ok=True); K=['026','014','012','010','008','006']; X={k:big(k) for k in K}
    leg=X['006'].copy(); m=np.zeros(leg.shape[:2],np.float32); m[2*650:2*860,2*425:2*600]=1; leg[...,3]*=m; leg=put(leg,'006'); n=0
    kneel=put(X['026'],'026')
    for i in range(54): save(breath(kneel,i,max(0,(i-42)/12)),n); n+=1
    for k in K[1:]:
        q=put(X[k],k); q=on(q,leg) if k!='006' else q
        for _ in range(2): save(q,n); n+=1
    print(n)
