"""Makes the chest that opens: chest.py <raw.glb> <view-front.jpg> <out.glb>

The model comes from the drawings in art/payout (RFab 3D, front and side view).
Here the lid is cut off at the seam and gets its hinge, both halves get an
inside, and the star lock is painted once more from the drawing, sharp.
Front looks towards +z, a metre is the width of the chest. Vertex colour:
red 0 the painted outside, 1 the glow inside, .5 the lining; green how deep."""
import sys,io,json,struct,pathlib
import numpy as np
from PIL import Image,ImageEnhance
sys.path.insert(0,str(pathlib.Path(__file__).parents[1]/'models'))
import prev
SEAM=.002; SIDE=1024
p,uv,t,tex=prev.load(sys.argv[1])
# the raw model looks towards +x
p=np.stack([-p[:,2],p[:,1],p[:,0]],1)
T=np.asarray(tex.convert('RGB')).astype(np.float32).copy(); N=T.shape[0]
# --- the star lock from the drawing
pic=np.asarray(Image.open(sys.argv[2]).convert('RGB')).astype(np.float32); PX,PY,PER=512.8,489.6,828*.98; GY=-.0045; R=.104
nrm=np.cross(p[t[:,1]]-p[t[:,0]],p[t[:,2]]-p[t[:,0]]); nrm/=np.linalg.norm(nrm,axis=1,keepdims=True)+1e-12
mid=p[t].mean(1); disc=(mid[:,2]>.385)&(np.hypot(mid[:,0],mid[:,1]-GY)<R+.03)&(nrm[:,2]>.25)
for a,b,c in t[disc]:
    q=uv[[a,b,c]]*N; lo=np.floor(q.min(0)-1).astype(int).clip(0,N-1); hi=np.ceil(q.max(0)+1).astype(int).clip(0,N-1)
    gx,gy=np.meshgrid(np.arange(lo[0],hi[0]+1),np.arange(lo[1],hi[1]+1)); x,y=gx+.5,gy+.5
    K=(q[1,1]-q[2,1])*(q[0,0]-q[2,0])+(q[2,0]-q[1,0])*(q[0,1]-q[2,1])
    if abs(K)<1e-9: continue
    u=((q[1,1]-q[2,1])*(x-q[2,0])+(q[2,0]-q[1,0])*(y-q[2,1]))/K; v=((q[2,1]-q[0,1])*(x-q[2,0])+(q[0,0]-q[2,0])*(y-q[2,1]))/K; w=1-u-v; e=-.12
    at=u[...,None]*p[a]+v[...,None]*p[b]+w[...,None]*p[c]; r=np.hypot(at[...,0],at[...,1]-GY); ok=(u>=e)&(v>=e)&(w>=e)&(r<R)
    sx=(PX+at[...,0]*PER).clip(0,1022); sy=(PY-(at[...,1]-GY)*PER).clip(0,1022); ix,iy=sx.astype(int),sy.astype(int); fx,fy=(sx-ix)[...,None],(sy-iy)[...,None]
    s=(pic[iy,ix]*(1-fx)+pic[iy,ix+1]*fx)*(1-fy)+(pic[iy+1,ix]*(1-fx)+pic[iy+1,ix+1]*fx)*fy
    k=np.clip((R-r)/.006,0,1)[...,None]; reg=T[lo[1]:hi[1]+1,lo[0]:hi[0]+1]; reg[ok]=(reg*(1-k)+s*k)[ok]
im=Image.fromarray(T.clip(0,255).astype(np.uint8)).resize((SIDE,SIDE),Image.LANCZOS); im=ImageEnhance.Color(im).enhance(1.18); im=ImageEnhance.Contrast(im).enhance(1.10)
# --- smooth normals across the seams of the texture
_,inv=np.unique(np.round(p*4096).astype(int),axis=0,return_inverse=True); inv=inv.ravel(); acc=np.zeros((inv.max()+1,3)); f=np.cross(p[t[:,1]]-p[t[:,0]],p[t[:,2]]-p[t[:,0]])
for k in range(3): np.add.at(acc,inv[t[:,k]],f)
n=acc[inv]; n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9)
V=np.concatenate([p,n,uv,np.zeros((len(p),2))],1) # place, normal, texture, kind and depth
lock=(mid[:,2]>.374)&(np.abs(mid[:,0])<.140)&(np.abs(mid[:,1])<.150)
parts={'body':[],'lid':[]}
def clip(poly,up):
    out=[]
    for i in range(len(poly)):
        a,b=poly[i],poly[(i+1)%len(poly)]; da,db=(a[1]-SEAM)*up,(b[1]-SEAM)*up
        if da>=0: out.append(a)
        if (da>=0)!=(db>=0): out.append(a+(b-a)*(da/(da-db)))
    return out
for i,tri in enumerate(t):
    v=V[tri]
    if lock[i]: parts['lid'].append(v); continue
    for name,up in (('lid',1),('body',-1)):
        if ((v[:,1]-SEAM)*up>=0).all(): parts[name].append(v); break
    else:
        for name,up in (('lid',1),('body',-1)):
            q=clip(list(v),up)
            for k in range(1,len(q)-1): parts[name].append(np.array([q[0],q[k],q[k+1]]))
# --- the insides
def spot(want): # a flat place of that colour in the texture
    a=np.asarray(im.resize((256,256),Image.BOX)).astype(int); d=np.abs(a-np.array(want)).sum(2); from scipy.ndimage import uniform_filter; y,x=np.unravel_index(uniform_filter(d.astype(float),7).argmin(),d.shape); return (x+.5)/256,(y+.5)/256
GOLDY=spot((222,150,20)); BLUE=spot((38,82,168))
def quad(name,c,nn,at,kind,deep):
    v=np.array([list(c[k])+list(nn)+list(at)+[kind,deep[k]] for k in range(4)],float)
    if np.dot(np.cross(v[1,:3]-v[0,:3],v[2,:3]-v[0,:3]),nn)<0: v=v[::-1]
    parts[name]+=[v[[0,1,2]],v[[0,2,3]]]
OX,OZ0,OZ1=.468,-.352,.364; IX,IZ0,IZ1=.405,-.285,.300; FLOOR=-.17; ARCH=.29
for name,ny,y in (('body',1,SEAM),('lid',-1,SEAM)):
    for x0,x1,z0,z1 in ((-OX,OX,IZ1,OZ1),(-OX,OX,OZ0,IZ0),(-OX,-IX,IZ0,IZ1),(IX,OX,IZ0,IZ1)): quad(name,[(x0,y,z0),(x1,y,z0),(x1,y,z1),(x0,y,z1)],(0,ny,0),GOLDY,0,(0,0,0,0))
for (x0,z0,x1,z1),nn in (((-IX,IZ0,IX,IZ0),(0,0,1)),((IX,IZ1,-IX,IZ1),(0,0,-1)),((-IX,IZ1,-IX,IZ0),(1,0,0)),((IX,IZ0,IX,IZ1),(-1,0,0))): quad('body',[(x0,SEAM,z0),(x1,SEAM,z1),(x1,FLOOR,z1),(x0,FLOOR,z0)],nn,BLUE,1,(0,0,1,1))
quad('body',[(-IX,FLOOR,IZ0),(IX,FLOOR,IZ0),(IX,FLOOR,IZ1),(-IX,FLOOR,IZ1)],(0,1,0),BLUE,1,(1,1,1,1))
# what the lock leaves open in the front of the box
quad('body',[(-.15,SEAM,.352),(.15,SEAM,.352),(.15,-.052,.352),(-.15,-.052,.352)],(0,0,1),GOLDY,0,(0,0,0,0)); quad('body',[(-.15,-.052,.318),(.15,-.052,.318),(.15,-.16,.318),(-.15,-.16,.318)],(0,0,1),BLUE,0,(0,0,0,0))
zc=(IZ0+IZ1)/2; rz=(IZ1-IZ0)/2; A=np.linspace(0,np.pi,15)
for a,b in zip(A,A[1:]):
    pa,pb=[(zc+rz*np.cos(k),SEAM+ARCH*np.sin(k)) for k in (a,b)]; m=(a+b)/2; da,db=np.sin(a),np.sin(b)
    quad('lid',[(-IX,pa[1],pa[0]),(IX,pa[1],pa[0]),(IX,pb[1],pb[0]),(-IX,pb[1],pb[0])],(0,-np.sin(m),-np.cos(m)),BLUE,.5,(da,da,db,db))
    for x,s in ((-IX,1),(IX,-1)):
        v=np.array([[x,SEAM,zc],[x,pa[1],pa[0]],[x,pb[1],pb[0]]]); w=np.array([list(k)+[s,0,0]+list(BLUE)+[.5,0 if i==0 else (da,db)[i-1]] for i,k in enumerate(v)],float)
        if np.cross(v[1]-v[0],v[2]-v[0])[0]*s<0: w=w[::-1]
        parts['lid'].append(w)
# --- one file, two parts, one texture. The lid turns around its hinge.
HINGE=np.array([0,SEAM,OZ0]); FOOT=p[:,1].min()
q=io.BytesIO(); im.save(q,'JPEG',quality=92); blobs=[q.getvalue()]; views=[]; acs=[]; meshes=[]
def add(x,target=None): blobs.append(x); return len(blobs)-1
for name in ('body','lid'):
    v=np.concatenate(parts[name]); v=v.copy(); v[:,:3]-=HINGE if name=='lid' else np.array([0,FOOT,0]); v[:,3:6]/=np.maximum(np.linalg.norm(v[:,3:6],axis=1,keepdims=True),1e-9)
    u,ix=np.unique(np.round(v,5),axis=0,return_inverse=True); ix=ix.ravel(); rgba=np.concatenate([u[:,8:9],u[:,9:10],np.zeros((len(u),1)),np.ones((len(u),1))],1)
    base=len(acs)
    for arr,ty,ct,tg in ((u[:,:3],'VEC3',5126,34962),(u[:,3:6],'VEC3',5126,34962),(u[:,6:8],'VEC2',5126,34962),(rgba,'VEC4',5126,34962),(ix,'SCALAR',5123,34963)):
        d=arr.astype('<f4' if ct==5126 else '<u2'); a={'bufferView':add(d.tobytes()),'componentType':ct,'count':len(arr),'type':ty}
        if ty=='VEC3' and len(acs)==base: a['min']=arr.min(0).tolist(); a['max']=arr.max(0).tolist()
        acs.append(a)
    meshes.append({'name':name,'primitives':[{'attributes':{'POSITION':base,'NORMAL':base+1,'TEXCOORD_0':base+2,'COLOR_0':base+3},'indices':base+4,'material':0}]}); print(name,len(u),'points',len(ix)//3,'triangles'); assert len(u)<65536
body=b''
for i,x in enumerate(blobs):
    while len(body)%4: body+=b'\0'
    views.append({'buffer':0,'byteOffset':len(body),'byteLength':len(x)}); body+=x
while len(body)%4: body+=b'\0'
j={'asset':{'version':'2.0'},'scene':0,'scenes':[{'nodes':[0,1]}],'nodes':[{'name':'body','mesh':0},{'name':'lid','mesh':1,'translation':[float(a) for a in HINGE-np.array([0,FOOT,0])]}],'meshes':meshes,'accessors':acs,'bufferViews':views,'buffers':[{'byteLength':len(body)}],'images':[{'bufferView':0,'mimeType':'image/jpeg'}],'textures':[{'source':0}],'materials':[{'pbrMetallicRoughness':{'baseColorTexture':{'index':0}}}]}
h=json.dumps(j).encode(); h+=b' '*(-len(h)%4); open(sys.argv[3],'wb').write(struct.pack('<III',0x46546C67,2,28+len(h)+len(body))+struct.pack('<II',len(h),0x4E4F534A)+h+struct.pack('<II',len(body),0x004E4942)+body); print('hinge',HINGE-np.array([0,FOOT,0]),'size',28+len(h)+len(body)); im.save(sys.argv[3].replace('.glb','_tex.png'))
