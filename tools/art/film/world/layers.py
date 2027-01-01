"""The layers of the living world around the gate (Stephen, 178; docs/living-world.md), cut free of their key colours.
layers.py land | clouds | sky  ->  tools/bridge3d/world_*.png   Nothing is painted here, only the background is taken away."""
import sys,cv2,numpy as np
cv2.setNumThreads(1)
R='/home/user/project-vega/'; A=R+'art/places/island/'; O=R+'tools/bridge3d/'
def spread(rgb,a): # the colours run on past the edge, so no key colour shines at it when the picture gets small
    m=(a>.97).astype(np.float32); c=rgb*m[...,None]; out=np.zeros_like(rgb); left=np.ones(a.shape,np.float32)
    for s in (1.5,4,12,40): w=cv2.GaussianBlur(m,(0,0),s); v=cv2.GaussianBlur(c,(0,0),s)/np.maximum(w,1e-4)[...,None]; k=np.clip(w*40,0,1)*left; out+=v*k[...,None]; left-=k
    return rgb*m[...,None]+out*(1-m[...,None])
def land():
    x=cv2.imread('/tmp/claude-0/s/083671405296/scratchpad/kn/g/land-2k.png').astype(np.float32); b,g,r=x[...,0],x[...,1],x[...,2]
    a=1-np.clip((np.minimum(b,r)-g-40)/150,0,1); a[cv2.GaussianBlur(a,(0,0),6)>.985]=1
    a=np.clip((a-.35)/.6,0,1); x=spread(x,a)
    x=np.dstack([x,a*255]); x=cv2.resize(x,(2048,878),interpolation=cv2.INTER_AREA); cv2.imwrite(O+'world_land.png',x.clip(0,255).astype(np.uint8)); print('land',x.shape)
def clouds():
    x=cv2.imread('/tmp/claude-0/s/083671405296/scratchpad/kn/g/clouds.png').astype(np.float32); b,g,r=x[...,0],x[...,1],x[...,2]
    a=1-np.clip((g-np.maximum(b,r)-4)/190,0,1); x=np.dstack([b,np.minimum(g,np.maximum(b,r)*1.0),r]); x=spread(np.clip(x/np.maximum(a,.35)[...,None],0,255)*1.0,a) # what the green shone through is taken out again
    n,lab,st,_=cv2.connectedComponentsWithStats((cv2.dilate(a,np.ones((41,41)))>.05).astype(np.uint8)); k=sorted([i for i in range(1,n) if st[i,4]>20000],key=lambda i:-st[i,4])[:6]; k.sort(key=lambda i:(st[i,1]>700,st[i,0])); print([tuple(st[i,:4]) for i in k])
    # two columns, three rows, every cloud stands on the lower edge of its field, in the middle
    W,H=1024,448; out=np.zeros((H*3,W*2,4),np.float32)
    for m,i in enumerate(k):
        X,Y,w,h=st[i,:4]; q=np.dstack([x[Y:Y+h,X:X+w],(a*(lab==i))[Y:Y+h,X:X+w]*255]); f=min((W-24)/w,(H-20)/h,1.15); q=cv2.resize(q,(int(w*f),int(h*f)),interpolation=cv2.INTER_AREA); y0=(m//2)*H+H-8-q.shape[0]; x0=(m%2)*W+(W-q.shape[1])//2; out[y0:y0+q.shape[0],x0:x0+q.shape[1]]=q
    e=out[...,3]/255; out[...,:3]=spread(out[...,:3],e); cv2.imwrite(O+'world_clouds.png',out.clip(0,255).astype(np.uint8)); print('clouds',out.shape)
def sky():
    x=cv2.imread('/tmp/claude-0/s/083671405296/scratchpad/kn/g/sky.png'); cv2.imwrite(O+'world_sky.jpg',cv2.resize(x,(1024,440),interpolation=cv2.INTER_AREA),[cv2.IMWRITE_JPEG_QUALITY,93])
W='/tmp/claude-0/s/083671405296/scratchpad/kn/world/'
def turbine(): # 24 drawings for a third of a turn, then it stands as at the start
    import glob
    F=sorted(glob.glob(W+'turbine/*.png')); cells=[]
    for k in range(24):
        x=cv2.imread(F[k*3+1]).astype(np.float32); b,g,r=x[...,0],x[...,1],x[...,2]
        a=1-np.clip((g-np.maximum(b,r)-6)/200,0,1); x=np.dstack([b,np.minimum(g,np.maximum(b,r)),r]); x=np.clip(x/np.maximum(a,.4)[...,None],0,255); x=spread(x,a)
        q=np.dstack([x,a*255]); cells.append(cv2.resize(q,(160,160),interpolation=cv2.INTER_AREA))
    o=np.vstack([np.hstack(cells[r*6:r*6+6]) for r in range(4)]); cv2.imwrite(O+'world_turbine.png',o.clip(0,255).astype(np.uint8)); print('turbine',o.shape)
def mist(): # 20 of the 120 drawings, white on black, the game fades from one to the next
    import glob
    F=sorted(glob.glob(W+'mist/*.png'))[:120]; cells=[]
    for k in range(20):
        x=cv2.imread(F[k*6]).astype(np.float32)[130:330]; x=np.clip((x-5)*255/250,0,255); x=cv2.copyMakeBorder(x,6,6,0,0,cv2.BORDER_CONSTANT); x[:, :6]=0; x[:, -6:]=0
        cells.append(cv2.resize(x,(480,120),interpolation=cv2.INTER_AREA))
    o=np.vstack([np.hstack(cells[r*4:r*4+4]) for r in range(5)]); cv2.imwrite(O+'world_mist.png',o.clip(0,255).astype(np.uint8)); print('mist',o.shape)
# Two strips of sky that go round: the far clouds above, the near ones below. Each cloud is one finished drawing, only its place is chosen here.
FAR=[(3,.02,.30,.62),(4,.20,.17,.50),(5,.36,.22,.70),(2,.52,.34,.55),(4,.72,.15,.80),(5,.86,.20,.58)]
NEAR=[(0,.04,.34,.98),(5,.27,.13,.60),(1,.44,.32,.94),(3,.70,.28,1.0),(4,.93,.14,.72)]
def strips():
    c=cv2.imread(O+'world_clouds.png',-1).astype(np.float32); H=440; L=2048; out=[]
    for row in (FAR,NEAR):
        s=np.zeros((H,L,4),np.float32)
        for (i,x,w,foot) in row:
            q=c[(i//2)*448:(i//2)*448+448,(i%2)*1024:(i%2)*1024+1024]; ys,xs=np.where(q[...,3]>8); q=q[ys.min():ys.max()+1,xs.min():xs.max()+1]; n=int(w*L*.62); q=cv2.resize(q,(n,int(q.shape[0]*n/q.shape[1])),interpolation=cv2.INTER_AREA)
            if q.shape[0]>H*foot-4: f=(H*foot-4)/q.shape[0]; q=cv2.resize(q,None,fx=f,fy=f,interpolation=cv2.INTER_AREA)
            y0=int(H*foot)-q.shape[0]; x0=int(x*L); col=(np.arange(q.shape[1])+x0)%L; a=q[...,3:]/255; d=s[y0:y0+q.shape[0],col]; ab=a+d[...,3:]/255*(1-a)
            rgb=(q[...,:3]*a+d[...,:3]*d[...,3:]/255*(1-a))/np.maximum(ab,1e-4); s[y0:y0+q.shape[0],col]=np.dstack([rgb,ab[...,0]*255])
        e=s[...,3]/255; s[...,:3]=spread(s[...,:3],e); out.append(s)
    o=np.vstack(out); cv2.imwrite(O+'world_strips.png',o.clip(0,255).astype(np.uint8)); print('strips',o.shape)
# The edge of the front ridge, traced on the painting (941 x 1672): what lies in the valleys is hidden behind it. A mask, no drawing.
RIDGE=[(128,276),(140,256),(150,248),(165,240),(172,228),(180,224),(190,232),(200,238),(206,236),(212,222),(222,212),(232,212),(245,226),(262,226),(275,230),(300,222),(325,222),(335,212),(345,208),(358,210),(390,210),(410,208),(430,203),(450,196),(470,191),(490,190),(520,188),(545,183),(590,178),(605,184),(620,190),(640,196),(650,202),(655,212),(680,224),(690,218),(700,212),(712,214),(720,220),(748,220),(755,226),(770,232),(780,240),(790,246),(800,238),(810,236),(820,242),(825,252),(838,262),(850,268),(865,278),(885,300),(885,403),(110,403),(110,300)]
def ridge():
    m=np.zeros((403*2,941*2),np.uint8); cv2.fillPoly(m,[np.array(RIDGE,np.int32)*2],255); m=cv2.resize(cv2.GaussianBlur(m,(0,0),1.6),(472,202),interpolation=cv2.INTER_AREA); cv2.imwrite(O+'world_ridge.png',m); print('ridge',m.shape)
# The sea, two halves of 40 drawings each (the bridge covers the middle). Left: points 0 to 400 of the painting, right:
# 541 to 941, both from line 232 to 640. The films are larger than the cells, so they only get smaller, nothing is made up.
def sea():
    import glob
    for side,x0 in (('left',0),('right',80)):
        F=sorted(glob.glob(W+'sea_%s/*.png'%side)); k=640/480; cells=[]
        for n in range(40): x=cv2.imread(F[n*3+1]); cells.append(cv2.resize(x[:int(408*k),int(x0*k):int((x0+400)*k)],(408,416),interpolation=cv2.INTER_AREA))
        for half in (0,1): o=np.vstack([np.hstack(cells[half*20+r*5:half*20+r*5+5]) for r in range(4)]); cv2.imwrite(O+'world_sea_%s%d.png'%(side,half),o); print(side,half,o.shape)
if __name__=='__main__':
    for n in sys.argv[1:]: globals()[n]()
