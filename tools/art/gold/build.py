"""Solid gold: digits, comma and rank letters with a round bevel, and the coin.
python3 build.py <ArchivoBlack-Regular.ttf> <tools/bridge3d>
Writes gold.glb (one mesh each, height 1, front towards +z), coin_relief.png
(normal of the struck face, alpha = how deep a spot lies) and gold_sky.png (what
the metal mirrors, all around, twice as bright as stored)."""
import sys,json,struct
import numpy as np
from fontTools.ttLib import TTFont
from fontTools.pens.recordingPen import DecomposingRecordingPen
import mapbox_earcut as earcut
from PIL import Image
from scipy import ndimage as nd
FONT,OUT=sys.argv[1:3]
f=TTFont(FONT); gs=f.getGlyphSet(); cmap=f.getBestCmap()
def outline(ch):
    pen=DecomposingRecordingPen(gs); gs[cmap[ord(ch)]].draw(pen); rings=[];r=[]
    for op,a in pen.value:
        if op=='moveTo': r=[a[0]]
        elif op=='lineTo': r.append(a[0])
        elif op=='qCurveTo':
            p0=np.array(r[-1],float); pts=[np.array(q,float) for q in a]
            for i in range(len(pts)-1):
                c=pts[i]; e=pts[i+1] if i==len(pts)-2 else (pts[i]+pts[i+1])/2
                for t in np.linspace(0,1,7)[1:]: r.append(tuple((1-t)**2*p0+2*t*(1-t)*c+t*t*e))
                p0=e
        elif op=='curveTo':
            p0,c1,c2,e=[np.array(q,float) for q in (r[-1],*a)]
            for t in np.linspace(0,1,9)[1:]: r.append(tuple((1-t)**3*p0+3*t*(1-t)**2*c1+3*t*t*(1-t)*c2+t**3*e))
        elif op in('closePath','endPath'):
            q=[r[0]]
            for p in r[1:]:
                if np.hypot(p[0]-q[-1][0],p[1]-q[-1][1])>3: q.append(p)
            if np.hypot(q[0][0]-q[-1][0],q[0][1]-q[-1][1])<=3: q.pop()
            rings.append(np.array(q,float))
    return rings
H=max(p[:,1].max() for p in outline('8'))
def solid(ch,depth=.30,bevel=.055):
    P=[];N=[];T=[]
    rings=[r/H for r in outline(ch)]; x0=min(r[:,0].min() for r in rings); x1=max(r[:,0].max() for r in rings); rings=[r-[(x0+x1)/2,.5] for r in rings]
    prof=[(0,-depth/2,0.)]+[(bevel*(1-np.cos(a)),depth/2-bevel+bevel*np.sin(a),a) for a in np.linspace(0,np.pi/2,6)]
    caps=[]
    for r in rings:
        n=len(r); e=np.roll(r,-1,0)-r; e/=np.linalg.norm(e,axis=1,keepdims=True); out=np.c_[-e[:,1],e[:,0]]   # outside of a clockwise TrueType outline
        prev=np.roll(out,1,0); m=(prev+out)/np.maximum(1+(prev*out).sum(1,keepdims=True),.35); hard=(prev*out).sum(1)<.80
        caps.append(r-m*bevel)
        for i in range(n):
            j=(i+1)%n
            na=out[i] if hard[i] else (prev[i]+out[i])/np.linalg.norm(prev[i]+out[i]); nb=out[i] if hard[j] else (out[i]+out[j])/np.linalg.norm(out[i]+out[j])
            base=len(P)
            for ins,z,a in prof:
                for v,mm,nn in((r[i],m[i],na),(r[j],m[j],nb)):
                    q=v-mm*ins; P.append((q[0],q[1],z)); N.append((nn[0]*np.cos(a),nn[1]*np.cos(a),np.sin(a)))
            for k in range(len(prof)-1):
                a=base+2*k; T+= [(a,a+2,a+1),(a+1,a+2,a+3)]
    # front, grouped into outer shapes with their holes
    area=lambda r: .5*np.sum(r[:,0]*np.roll(r[:,1],-1)-np.roll(r[:,0],-1)*r[:,1])
    outer=[c for c in caps if area(c)<0]; holes=[c for c in caps if area(c)>=0]
    for o in outer:
        mine=[h for h in holes if o[:,0].min()<h[:,0].mean()<o[:,0].max() and o[:,1].min()<h[:,1].mean()<o[:,1].max()]
        v=np.concatenate([o]+mine); ends=np.cumsum([len(x) for x in [o]+mine]).astype(np.uint32); t=earcut.triangulate_float64(v,ends).reshape(-1,3); base=len(P)
        for q in v: P.append((q[0],q[1],depth/2)); N.append((0,0,1))
        for a,b,c in t:
            g,q=v[b]-v[a],v[c]-v[a]; s=g[0]*q[1]-g[1]*q[0]; T.append((base+a,base+b,base+c) if s>0 else (base+a,base+c,base+b))
    P=np.array(P);N=np.array(N);T=np.array(T); c=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]); flip=(c*N[T].sum(1)).sum(1)<0; T[flip]=T[flip][:,::-1]
    return P,N,P[:,:2]+.5,T
def coin(seg=20,R=.5,th=.045):
    P=[];N=[];U=[];T=[]
    for s in(1,-1):
        b=len(P); P.append((0,0,s*th));N.append((0,0,s));U.append((.5,.5))
        for i in range(seg): a=i*2*np.pi/seg; P.append((.47*np.cos(a),.47*np.sin(a),s*th));N.append((0,0,s));U.append((.5+.47*np.cos(a)*s,.5-.47*np.sin(a)))
        for i in range(seg): t=(b,b+1+i,b+1+(i+1)%seg); T.append(t if s>0 else t[::-1])
    prof=[(.47,th,.75),(R,th*.62,.25),(R,-th*.62,-.25),(.47,-th,-.75)]
    for k in range(3):
        b=len(P)
        for i in range(seg+1):
            a=i*2*np.pi/seg
            for r,z,nz in(prof[k],prof[k+1]):
                q=np.array([np.cos(a),np.sin(a),nz]); q/=np.linalg.norm(q); P.append((r*np.cos(a),r*np.sin(a),z));N.append(tuple(q));U.append((2+i/seg,z))
        for i in range(seg): a=b+2*i; T+=[(a,a+1,a+2),(a+1,a+3,a+2)]
    P=np.array(P);N=np.array(N);T=np.array(T); c=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]); flip=(c*N[T].sum(1)).sum(1)<0; T[flip]=T[flip][:,::-1]
    return P,N,np.array(U),T
names=list('0123456789')+['comma','S','A','B','C','coin']; M=[solid(',' if n=='comma' else n) if n!='coin' else coin() for n in names]
views=[];acc=[];mesh=[];nodes=[];body=b''
def put(x,target):
    global body
    while len(body)%4: body+=b'\0'
    views.append({'buffer':0,'byteOffset':len(body),'byteLength':len(x),'target':target}); body+=x; return len(views)-1
for n,(p,no,u,t) in zip(names,M):
    a=[]
    for x,ty in((p,'VEC3'),(no,'VEC3'),(u,'VEC2')):
        d={'bufferView':put(np.asarray(x,'<f4').tobytes(),34962),'componentType':5126,'count':len(x),'type':ty}
        if len(a)==0: d['min']=np.asarray(x,'f4').min(0).tolist(); d['max']=np.asarray(x,'f4').max(0).tolist()
        acc.append(d); a.append(len(acc)-1)
    acc.append({'bufferView':put(t.astype('<u2').tobytes(),34963),'componentType':5123,'count':t.size,'type':'SCALAR'})
    mesh.append({'name':n,'primitives':[{'attributes':{'POSITION':a[0],'NORMAL':a[1],'TEXCOORD_0':a[2]},'indices':len(acc)-1}]}); nodes.append({'name':n,'mesh':len(mesh)-1}); print(n,len(p),len(t),'wide %.3f'%np.ptp(p[:,0]))
while len(body)%4: body+=b'\0'
j=json.dumps({'asset':{'version':'2.0'},'scene':0,'scenes':[{'nodes':list(range(len(nodes)))}],'nodes':nodes,'meshes':mesh,'accessors':acc,'bufferViews':views,'buffers':[{'byteLength':len(body)}]}).encode(); j+=b' '*(-len(j)%4)
open(OUT+'/gold.glb','wb').write(struct.pack('<III',0x46546C67,2,28+len(j)+len(body))+struct.pack('<II',len(j),0x4E4F534A)+j+struct.pack('<II',len(body),0x004E4942)+body)
# The struck face: rim, a ring of pearls, a faceted star.
n=1024; y,x=np.mgrid[0:n,0:n]; x=(x+.5)/n*2-1; y=1-(y+.5)/n*2; r=np.hypot(x,y); a=np.arctan2(y,x); sm=lambda e0,e1,v: (lambda t:t*t*(3-2*t))(np.clip((v-e0)/(e1-e0),0,1))
h=.9*sm(.80,.85,r)*(1-sm(.95,1.0,r)); k=48; pa=(a/(2*np.pi)*k)%1-.5; pr=np.hypot(pa*2*np.pi/k*.72,r-.72); h+=.55*np.sqrt(np.clip(1-(pr/.036)**2,0,1))
sa=np.abs(((a-np.pi/2)/(2*np.pi)*5+.5)%1-.5)*2*np.pi/5; Ro,Ri=.60,.27; # distance inside the star along its edge
p1=np.array([Ro,0]); p2=np.array([Ri*np.cos(np.pi/5),Ri*np.sin(np.pi/5)]); e=p2-p1; en=np.array([-e[1],e[0]])/np.hypot(*e); px,py=r*np.cos(sa),r*np.sin(sa); d=-((px-p1[0])*en[0]+(py-p1[1])*en[1]); d=d if d[n//2,n//2]>0 else -d
h+=np.where(d>0,.35+2.6*np.clip(d,0,.4),0)*sm(-.004,.012,d); h+=.10*sm(.60,.62,r)*(1-sm(.635,.655,r))
h=nd.gaussian_filter(h,2.0); gy,gx=np.gradient(h); q=np.dstack([-gx*n/2*.055*2,gy*n/2*.055*2,np.ones_like(h)]); q/=np.linalg.norm(q,axis=2,keepdims=True); cav=np.clip(.5+(h-nd.gaussian_filter(h,26))*1.1,0,1)
im=np.dstack([q[...,0]*.5+.5,q[...,1]*.5+.5,q[...,2]*.5+.5,cav*.75+.25]); Image.fromarray((im*255+.5).astype('uint8')).resize((512,512),Image.LANCZOS).save(OUT+'/coin_relief.png')
# What the gold mirrors: a deep sky with clouds and the sun, a dark line of sea and rock, the bright road.
W,Hh=512,256; v,u=np.mgrid[0:Hh,0:W]; el=np.pi/2-(v+.5)/Hh*np.pi; az=((u+.5)/W-.5)*2*np.pi; d=np.dstack([np.cos(el)*np.sin(az),np.sin(el),np.cos(el)*np.cos(az)]); up=d[...,1]; rng=np.random.default_rng(5)
mix=lambda a,b,t:np.array(a)*(1-t[...,None])+np.array(b)*t[...,None]
sky=mix([1.0,1.02,1.05],[.62,.72,.95],np.clip(up/.75,0,1)**.7)
cloud=sum(nd.gaussian_filter(rng.standard_normal((Hh,W)),(s*.6,s*1.6),mode='wrap')*s*w for s,w in((22,1.),(11,.6),(5,.35))); cloud=sm(.12,.55,cloud/np.std(cloud)*.42)*sm(.02,.2,up)*(1-sm(.75,.95,up)); sky=sky*(1-cloud[...,None])+np.array([1.35,1.33,1.28])*cloud[...,None]
low=mix([.05,.075,.12],[.62,.47,.33],sm(.06,.55,-up)); low=low*(1-.35*sm(.6,1,-up))[...,None]
c=np.where((up>0)[...,None],sky,low); sun=np.array([-.52,.74,.42]); sun/=np.linalg.norm(sun); s=(d*sun).sum(2); c=c+np.array([1.9,1.7,1.35])*np.exp(-(1-s)/.012)[...,None]+np.array([.5,.42,.3])*np.exp(-(1-s)/.10)[...,None]
c=nd.gaussian_filter(c,(1.2,1.2,0),mode=('nearest','wrap','nearest')); Image.fromarray((np.clip(c/2,0,1)**(1/2.2)*255+.5).astype('uint8')).save(OUT+'/gold_sky.png')
