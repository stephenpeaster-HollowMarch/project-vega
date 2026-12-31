"""Plain grey robot, the shield arm in its own colours, so that everybody sees what carries what."""
import sys; sys.argv=['x','tools/bridge3d']; sys.path.insert(0,'tools/art')
import pose_dreadnought as pd
from pose_dreadnought import *
from PIL import ImageDraw
w=lambda *n:sum((W*(JO==JN.index(NAME[x]))).sum(1) for x in n)
hand=[x for x in NAME if x.startswith('LeftHand')and NAME[x] in JN]
up_,fo,ca=w('LeftArm')[F].mean(1),w('LeftForeArm')[F].mean(1),w(*hand)[F].mean(1)
g=FC.mean(1); COL=np.clip(np.stack([g*.45+118]*3,1),0,235)
gold=(FC[:,0]>150)&(FC[:,1]>110)&(FC[:,2]<110); COL[gold]=(226,180,60)
COL[up_>.5]=(150,95,95); COL[fo>.5]=(225,45,50); COL[ca>.5]=(70,74,84)
def horn():
    """the pieces of the mesh that are the horns: joined gold faces above the chin, near the middle"""
    R=skin(glob()); key=np.unique(R.round(4),axis=0,return_inverse=True)[1].ravel(); par=np.arange(key.max()+1)
    def f(i):
        while par[i]!=i: par[i]=par[par[i]]; i=par[i]
        return i
    for a,b,c in key[F[gold]]: par[f(a)]=f(b); par[f(b)]=f(c)
    root=np.array([f(i) for i in range(len(par))])[key]; out=np.zeros(len(R),bool)
    for q in np.unique(root[F[gold].ravel()]):
        m=root==q
        if m.sum()>20 and abs(R[m][:,2]).mean()<.2 and R[m][:,1].max()>.8: out|=m
    m=(R[:,1]>.70)&(abs(R[:,2])<.12); return out|m
HORN=horn(); print('horn points',HORN.sum())
def low(z): c,s=np.cos(z),np.sin(z); return {'LeftShoulder':np.array([[1,0,0],[0,c,-s],[0,s,c]])}
ONE=dict(up=(.72,-.75,.05),fore=(.08,-.62,1),roll=.27,out=.142,shift=.03,turns=low(-.35))
TWO=dict(up=(.45,-.85,-.75),fore=(.3,-.4,1),out=.135,shift=-.005,turns=low(-.3))
def shot(arm,view,size=900,alpha=.16,span=1.08):
    b=build(**arm); S_,keep,parts,glass,m=b; S_=S_.copy(); S_[HORN]=skin(glob())[HORN]; s=Shot(VIEWS[view] if isinstance(view,str) else view,size,span=span); s.tris(S_[F[keep]],COL[keep])
    for i,(n,t,c) in enumerate(parts):
        c=(20,20,24) if n=='mount' else (120,124,134) if n in('stump','collar') else c
        s.tris(t,np.tile(np.array(c,float),(len(t),1)),lit=n in('stump','collar','mount','rim'),pid=2+i)
    s.tris(glass,np.tile(np.array([60,140,235.]),(len(glass),1)),lit=False,alpha=alpha); return s.out(),m
if __name__=='__main__':
    T={'a':dict(up=(.30,-.95,.0),fore=(.2,-.25,1),out=.125,shift=.02),'b':dict(up=(.2,-1,-.1),fore=(.3,-.2,1),out=.125,shift=.03),'c':dict(up=(.35,-.9,.15),fore=(.15,-.25,1),out=.125,shift=.0),'d':dict(ARM,up=(.35,-.8,-.6),shift=-.01,out=.14),'e':dict(ARM,up=(.2,-.85,-.75),fore=(.35,-.25,1),shift=0,out=.14)}
    o=Image.new('RGB',(5*480,480),'white'); d=ImageDraw.Draw(o)
    for i,(n,a) in enumerate(T.items()): im,m=shot(a,'front',480); o.paste(im,(i*480,0)); d.text((i*480+8,8),n,fill='black',font_size=24)
    o.save('try.png')
