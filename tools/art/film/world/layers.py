"""The layers of the living world around the gate (Stephen, 178; docs/living-world.md), cut free of their key colours.
layers.py land | clouds | sky  ->  tools/bridge3d/world_*.png   Nothing is painted here, only the background is taken away."""
import sys,cv2,numpy as np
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
if __name__=='__main__':
    for n in sys.argv[1:]: globals()[n]()
