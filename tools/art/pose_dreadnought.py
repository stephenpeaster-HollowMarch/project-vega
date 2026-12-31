#!/usr/bin/env python3
"""Bends the Dreadnought's left arm, bolts the shield to the forearm bone and photographs him. Needs only numpy and Pillow.
  python3 pose_dreadnought.py <folder with dreadnought.glb and dreadnought_parts.glb> <output folder> [view ...]
Views: see VIEWS. A camera of your own: add a line there (x = in front of him, y = up, -z = his left, the shield side).
What to change is in ARM: up = direction of the upper arm, fore = direction of the forearm, roll = turn of the forearm,
out = distance of the glass from the forearm, shift = the disc along the forearm. SC = size of the shield (1 = as painted)."""
import json,struct,io,os,sys,numpy as np
from PIL import Image
R=os.path.join(sys.argv[1] if len(sys.argv)>1 else 'tools/bridge3d','')
def glb(n):
    b=open(R+n,'rb').read(); l=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+l]); return j,b[20+l+8:]
T={5126:np.float32,5121:np.uint8,5123:np.uint16,5125:np.uint32}; N={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def acc(j,B,i):
    a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; n=N[a['type']]; t=np.dtype(T[a['componentType']]); o=v.get('byteOffset',0)+a.get('byteOffset',0); s=v.get('byteStride',0) or n*t.itemsize
    if s==n*t.itemsize: return np.frombuffer(B,t,a['count']*n,o).reshape(-1,n)
    return np.stack([np.frombuffer(B,t,n,o+k*s) for k in range(a['count'])])
J,B=glb('dreadnought.glb'); P=J['meshes'][0]['primitives'][0]
V=acc(J,B,0).astype(float); UV=acc(J,B,2); JO=acc(J,B,3); W=acc(J,B,4).astype(float); F=acc(J,B,P['indices']).reshape(-1,3).astype(int)
IB=acc(J,B,J['skins'][0]['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1).astype(float); JN=J['skins'][0]['joints']
K,KB=glb('dreadnought_parts.glb'); v=K['bufferViews'][K['images'][0]['bufferView']]; TEX=np.asarray(Image.open(io.BytesIO(KB[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']])).convert('RGB')).astype(float)
KP=K['meshes'][0]['primitives'][0]; UV2=acc(K,KB,KP['attributes']['TEXCOORD_0']); F2=acc(K,KB,KP['indices']).reshape(-1,3).astype(int); V2=acc(K,KB,KP['attributes']['POSITION'])
NAME={n.get('name','').replace('mixamorig:',''):i for i,n in enumerate(J['nodes'])}; PAR={c:i for i,n in enumerate(J['nodes']) for c in n.get('children',[])}
def rotq(q): x,y,z,w=q; return np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
def loc(n):
    m=np.eye(4); s=np.array(n.get('scale',[1,1,1])); m[:3,:3]=rotq(n.get('rotation',[0,0,0,1]))*s; m[:3,3]=n.get('translation',[0,0,0]); return m
LOC=[loc(n) for n in J['nodes']]
def glob(turns={}):   # turns: bone -> world 3x3 rotation applied about its joint, parents first
    G={}
    def g(i):
        if i in G: return G[i]
        m=(g(PAR[i]) if i in PAR else np.eye(4))@LOC[i]; r=turns.get(J['nodes'][i].get('name','').replace('mixamorig:',''))
        if r is not None: m=m.copy(); m[:3,:3]=r(m,G)@m[:3,:3] if callable(r) else r@m[:3,:3]
        G[i]=m; return m
    for i in range(len(J['nodes'])): g(i)
    return G
def skin(G):
    M=np.stack([G[n]@IB[k] for k,n in enumerate(JN)]); H=np.c_[V,np.ones(len(V))]; return np.einsum('vk,vkij,vj->vi',W,M[JO],H)[:,:3]
# colour per face from the textured twin
c1=V[F].mean(1); off=V2.min(0)-V.min(0); c2=V2[F2].mean(1)-off; uv=UV2[F2].mean(1)
def near(a,b):
    out=np.empty(len(a),int)
    for s in range(0,len(a),500): out[s:s+500]=((a[s:s+500,None]-b[None])**2).sum(2).argmin(1)
    return out
h,w=TEX.shape[:2]; k=near(c1,c2); FC=TEX[(uv[k,1]%1*(h-1)).astype(int),(uv[k,0]%1*(w-1)).astype(int)]
def aim(child,to,roll=0.0):
    """bone rotation in world: its child joint goes to direction `to`, then a roll about that direction"""
    to=np.array(to,float)/np.linalg.norm(to)
    def f(m,G):
        d=m[:3,:3]@np.array(J['nodes'][NAME[child]]['translation']); d/=np.linalg.norm(d); v=np.cross(d,to); c=d@to; X=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]); r=np.eye(3)+X+X@X/(1+c)
        a=to; K=np.array([[0,-a[2],a[1]],[a[2],0,-a[0]],[-a[1],a[0],0]]); q=np.eye(3)+np.sin(roll)*K+(1-np.cos(roll))*K@K; return q@r
    return f
class Shot:
    def __init__(s,eye_dir,size=900,mid=(0,.42,0),span=1.08,up=(0,1,0)):
        z=np.array(eye_dir,float); z/=np.linalg.norm(z); x=np.cross(up,z); x/=np.linalg.norm(x); y=np.cross(z,x); s.M=np.stack([x,y,z]); s.mid=np.array(mid); s.k=size/span; s.n=size
        s.img=np.full((size,size,3),(222,225,230),float); s.z=np.full((size,size),-9.); s.L=np.array([.35,.7,.6]); s.L/=np.linalg.norm(s.L); s.id=np.zeros((size,size),int)
    def px(s,p): q=(p-s.mid)@s.M.T; return np.c_[s.n/2+q[:,0]*s.k, s.n/2-q[:,1]*s.k, q[:,2]]
    def tris(s,P3,col,lit=True,alpha=1.0,pid=1):
        q=s.px(P3.reshape(-1,3)).reshape(-1,3,3)
        nrm=np.cross(P3[:,1]-P3[:,0],P3[:,2]-P3[:,0])@s.M.T; nrm/=np.linalg.norm(nrm,axis=1,keepdims=True)+1e-12; sh=nrm@s.L; sh=np.where(sh>.35,1.05,np.where(sh>-.1,.82,.6)) if lit else np.ones(len(nrm))
        for t,c,g in zip(q,col,sh):
            x0,y0=np.floor(t[:,:2].min(0)).astype(int); x1,y1=np.ceil(t[:,:2].max(0)).astype(int); x0=max(x0,0); y0=max(y0,0); x1=min(x1,s.n-1); y1=min(y1,s.n-1)
            if x1<x0 or y1<y0: continue
            X,Y=np.meshgrid(np.arange(x0,x1+1)+.5,np.arange(y0,y1+1)+.5); (ax,ay,az),(bx,by,bz),(cx,cy,cz)=t; d=(by-cy)*(ax-cx)+(cx-bx)*(ay-cy)
            if abs(d)<1e-9: continue
            u=((by-cy)*(X-cx)+(cx-bx)*(Y-cy))/d; v=((cy-ay)*(X-cx)+(ax-cx)*(Y-cy))/d; o=1-u-v; Z=u*az+v*bz+o*cz; m=(u>=-1e-6)&(v>=-1e-6)&(o>=-1e-6)&(Z>s.z[y0:y1+1,x0:x1+1])
            I=s.img[y0:y1+1,x0:x1+1]; I[m]=I[m]*(1-alpha)+np.minimum(np.array(c)*g,255)*alpha
            if alpha==1: s.z[y0:y1+1,x0:x1+1][m]=Z[m]; s.id[y0:y1+1,x0:x1+1][m]=pid
    def out(s):
        im=s.img.copy(); e=np.zeros(s.z.shape,bool)
        for a in (0,1): d=np.abs(np.diff(s.z,axis=a)); i=np.diff(s.id,axis=a)!=0; m=(d>.018)|i; e[tuple(slice(0,-1) if b==a else slice(None) for b in (0,1))]|=m
        im[e]=(25,18,22); return Image.fromarray(im.clip(0,255).astype(np.uint8))
def box(c,ax,half):  # c centre, ax 3 axes rows, half sizes
    P=np.array([[i,j,k] for i in(-1,1) for j in(-1,1) for k in(-1,1)])*half@ax+c; Q=[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)]; return np.array([[P[a],P[b],P[c_]] for q in Q for a,b,c_ in ((q[0],q[1],q[2]),(q[0],q[2],q[3]))])
def cyl(a,b,r0,r1,n=20):
    a=np.array(a);b=np.array(b); d=b-a; d=d/np.linalg.norm(d); u=np.cross(d,[.3,.9,.1]); u/=np.linalg.norm(u); v=np.cross(d,u); t=np.linspace(0,2*np.pi,n,endpoint=False); A=a+r0*(np.cos(t)[:,None]*u+np.sin(t)[:,None]*v); Bb=b+r1*(np.cos(t)[:,None]*u+np.sin(t)[:,None]*v); T=[]
    for i in range(n): k=(i+1)%n; T+=[[A[i],A[k],Bb[i]],[A[k],Bb[k],Bb[i]],[a,A[k],A[i]],[b,Bb[i],Bb[k]]]
    return np.array(T)
VIEWS={'front':(1,.03,0),'quarter shield':(1,.06,-.85),'shield side':(0,.03,-1),'back':(-1,.03,0),'sword side':(0,.03,1),'quarter sword':(1,.06,.85)}
BL,GR,DK=(70,150,240),(110,112,122),(52,50,60)
# the shield's outline read off the approved front view (pixels), disc at 623,513, 865 px = his full height .879
OUT=np.array([(430,322),(690,255),(731,300),(731,605),(743,625),(735,648),(735,888),(703,925),(615,960),(550,915),(492,712),(458,682),(385,378)],float)
k=.879/865; O2=np.c_[(OUT[:,0]-623)*k,(513-OUT[:,1])*k]
SC=.86
def build(up=(.45,-.62,-.55),fore=(.22,-.06,1),roll=0.0,out=.105,shift=0.0,sword=True,shield=True,turns={},mount=True):
    t={'LeftArm':aim('LeftForeArm',up),'LeftForeArm':aim('LeftHand',fore,roll)}
    if sword: t['RightHand']=lambda m,G:np.eye(3)
    t.update(turns); G=glob(t); S=skin(G); w=lambda n:(W*(JO==JN.index(NAME[n]))).sum(1)
    fr=w('RightForeArm')+w('RightHand'); keep=np.ones(len(F),bool)
    e=G[NAME['RightForeArm']][:3,3]; hd=G[NAME['RightHand']][:3,3]; d=(hd-e)/np.linalg.norm(hd-e)
    parts=[]
    if sword:
        c=S[F].mean(1); keep=~(fr[F].mean(1)>.30); a=e-d*.01
        parts+=[('stump',cyl(e-d*.05,e+d*.07,.062,.05,14),(150,40,46)),('collar',cyl(e-d*.005,e+d*.03,.078,.078,22),(205,50,60)),('wires',cyl(e+d*.07,e+d*.10,.042,.034,10),DK)]
        side=np.cross(d,[1,0,0]); side/=np.linalg.norm(side); th=np.cross(d,side); base=e+d*.09; L=.40; wd=.036; tt=.010
        b=box(base+d*L*.42,np.stack([d,side,th]),np.array([L*.42,wd,tt])); tip=base+d*L; q=[base+d*L*.84+s1*side*wd+s2*th*tt for s1,s2 in((1,1),(-1,1),(-1,-1),(1,-1))]; b=np.concatenate([b,np.array([[q[i],q[(i+1)%4],tip] for i in range(4)])]); parts.append(('sword',b,(255,140,60)))
    el=G[NAME['LeftForeArm']][:3,3]; lh=G[NAME['LeftHand']][:3,3]; f=(lh-el)/np.linalg.norm(lh-el); mid=el+f*(.055+shift)
    Up=np.array([0,1.,0]); Up=Up-f*(Up@f); Up/=np.linalg.norm(Up); nrm=np.cross(Up,f); nrm=nrm if nrm[0]>0 else -nrm   # away from the forearm, to the front
    right=np.cross(np.array([0,1.,0]),nrm); right/=np.linalg.norm(right); up=np.cross(nrm,right)
    C=mid+nrm*out; sh=[]
    if shield:
        q=C+SC*(O2[:,:1]*right+O2[:,1:]*up); inn=C+SC*((O2*.90)[:,:1]*right+(O2*.92)[:,1:]*up); th=.012; n=len(q); rim=[]
        for s1 in (-th,th):
            for i in range(n):
                m=(i+1)%n; rim+=[[q[i]+nrm*s1,q[m]+nrm*s1,inn[i]+nrm*s1],[q[m]+nrm*s1,inn[m]+nrm*s1,inn[i]+nrm*s1]]
        for A in (q,inn):
            for i in range(n): m=(i+1)%n; rim+=[[A[i]-nrm*th,A[m]-nrm*th,A[i]+nrm*th],[A[m]-nrm*th,A[m]+nrm*th,A[i]+nrm*th]]
        parts.append(('rim',np.array(rim),(150,232,250)))
        P=lambda x,y:C+SC*((x-623)*k*right+(513-y)*k*up)
        def bar(a,b):
            v=b-a; L=np.linalg.norm(v); v/=L; s_=np.cross(nrm,v); return box((a+b)/2,np.stack([v,s_,nrm]),np.array([L/2,.011,.006]))
        parts.append(('bands',np.concatenate([bar(P(430,450),P(623,513)),bar(P(720,390),P(623,513)),bar(P(623,513),P(648,728)),bar(P(482,682),P(648,728)),bar(P(712,655),P(648,728))]),(235,252,255)))
        parts.append(('disc',cyl(C-nrm*.008,C+nrm*.016,.030,.030,24),(255,255,255)))
        glass=np.array([[C,inn[i],inn[(i+1)%n]] for i in range(n)])
    if mount: parts.append(('mount',np.concatenate([cyl(mid+nrm*.03,C-nrm*.008,.034,.034,18),cyl(mid-f*.022,mid+f*.022,.082,.082,24)]),DK))
    return S,keep,parts,(glass if shield else None),dict(elbow=el,hand=lh,f=f,mid=mid,C=C,n=nrm,frame=[C+SC*((x-623)*k*right+(513-y)*k*up) for x,y in ((385,255),(743,255),(743,960),(385,960))])
def draw(b,view,size=900,**kw):
    S,keep,parts,glass,_=b; s=Shot(VIEWS[view] if isinstance(view,str) else view,size,**kw); s.tris(S[F[keep]],FC[keep])
    for i,(n,t,c) in enumerate(parts): s.tris(t,np.tile(np.array(c,float),(len(t),1)),lit=n in('stump','collar','mount','rim'),pid=2+i)
    if glass is not None: s.tris(glass,np.tile(np.array([60,140,235.]),(len(glass),1)),lit=False,alpha=.42)
    return s.out()

ARM=dict(up=(.5,-.8,-.3),fore=(.2,-.3,1),roll=0.0,out=.125,shift=0)
if __name__=='__main__':
    o=sys.argv[2]; os.makedirs(o,exist_ok=True)
    frames={}
    for v in sys.argv[3:] or list(VIEWS):
        q=Shot(VIEWS[v],1024).px(np.array(build(**ARM)[4]['frame']))[:,:2]; frames[v]=q.round(1).tolist()
        n=v.replace(' ','-'); draw(build(**ARM),v,1024).save(os.path.join(o,'guide-'+n+'.png')); draw(build(**ARM,shield=False,mount=False),v,1024).save(os.path.join(o,'guide-'+n+'-arm-only.png')); print(n)
    json.dump(frames,open(os.path.join(o,'shield-frames%s.json'%('-'+sys.argv[3].replace(' ','-') if len(sys.argv)>3 else '')),'w'),indent=1)   # top left, top right, bottom right, bottom left of the shield, in pixels
