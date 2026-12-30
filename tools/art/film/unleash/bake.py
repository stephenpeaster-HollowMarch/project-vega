"""The UNLEASH button: python3 bake.py <folder with fr/*.png> <assets/ui>.
The film drifts a little closer, so every picture is set back onto the outline
of the first one. The panel is kept once, the glass as 48 pictures. The end of
the film runs into its start. Nyx gets the same film in violet."""
import sys,glob
import numpy as np
from PIL import Image,ImageOps
from scipy import ndimage as nd
D,OUT=sys.argv[1:3]
WIDE=600                         # the panel in the game file
GLASS=(250,305,1315,660)         # what moves, in the film, which gets a rim of 100
A=[ImageOps.expand(Image.open(f).convert('RGB'),100) for f in sorted(glob.glob(D+'/fr/*.png'))]
def box(m):
    a=np.asarray(m).astype(int); b=(a[...,2]>150)&(a[...,2]-a[...,0]>70)
    xs=np.where(b.sum(0)>3)[0]; ys=np.where(b.sum(1)>200)[0]; return np.array([xs[0],ys[0],xs[-1],ys[-1]],float)
B=np.array([box(m) for m in A]); B=nd.gaussian_filter1d(B,3,axis=0,mode='nearest'); E=B[0]
k=WIDE/(E[2]-E[0]); PAD=44; SIZE=(WIDE+2*PAD,int((E[3]-E[1])*k)+2*PAD)
def set_back(m,b):
    sx=(b[2]-b[0])/(E[2]-E[0]); sy=(b[3]-b[1])/(E[3]-E[1])
    m=m.transform(m.size,Image.AFFINE,(sx,0,b[0]-E[0]*sx,0,sy,b[1]-E[1]*sy),Image.BICUBIC)
    x,y=E[0]-PAD/k,E[1]-PAD/k
    return np.asarray(m.resize(SIZE,Image.LANCZOS,(x,y,x+SIZE[0]/k,y+SIZE[1]/k))).astype(float)/255
A=[set_back(m,b) for m,b in zip(A,B)]
frames=[]
for i in range(48):
    n=8+2*i; f=A[n]; t=(i-43)/5
    if t>0: f=f*(1-t)+A[n-98]*t if n>=98 else f
    frames.append(f)
base=np.median(np.array(A[::4]),axis=0)
# Solid inside its outline, light only outside of it.
line=(base[...,2]>.55)&(base[...,2]-base[...,0]>.25)
body=nd.binary_fill_holes(nd.binary_closing(line,iterations=2)); body=nd.gaussian_filter(nd.binary_erosion(body,iterations=1).astype(float),.8)
def cut(rgb,solid):
    glow=np.clip((rgb.max(2)-.02)/.98,0,1); a=np.maximum(solid,glow*(1-solid)); u=np.where(a[...,None]>.004,rgb/np.maximum(a[...,None],.004),0)
    return np.dstack([np.where(solid[...,None]>.5,rgb,np.clip(u,0,1)),a])
def violet(c):
    r=np.clip((c[...,0]-c[...,2])*2.2,0,1)[...,None]; l=(c[...,:3]@np.array([.45,.45,.1]))[...,None]
    hue=np.array([.80,.42,1.55])*l*1.12+np.array([1,1,1])*np.clip((l-.62)/.38,0,1)*.5
    return np.dstack([np.clip(c[...,:3]*(1-r)+hue*r,0,1),c[...,3]]) if c.shape[2]==4 else np.clip(c*(1-r)+hue*r,0,1)
def save(c,p): Image.fromarray((np.clip(c,0,1)*255+.5).astype('uint8')).save(p)
x0,y0,x1,y1=[int(round(v)) for v in ((GLASS[0]-E[0])*k+PAD,(GLASS[1]-E[1])*k+PAD,(GLASS[2]-E[0])*k+PAD,(GLASS[3]-E[1])*k+PAD)]
w,h=x1-x0,y1-y0; cols=2048//w; rows=-(-48//cols)
# The edge of the window fades out, so no seam shows against the still panel.
yy,xx=np.mgrid[0:h,0:w]; soft=np.clip(np.minimum.reduce([xx,yy,w-1-xx,h-1-yy])/7,0,1)
for who,tone in (('vega',lambda c:c),('nyx',violet)):
    save(tone(cut(base,body)),f'{OUT}/{who}_unleash.png')
    sheet=np.zeros((rows*h,cols*w,4))
    for i,f in enumerate(frames):
        c=tone(f)[y0:y1,x0:x1]; s=body[y0:y1,x0:x1]*soft
        sheet[i//cols*h:(i//cols+1)*h,i%cols*w:(i%cols+1)*w]=np.dstack([c,s])
    save(sheet,f'{OUT}/{who}_unleash_glass.png')
    # The light it throws on what is around it.
    t=tone(base)*body[...,None]; q=np.zeros((SIZE[1]+240,SIZE[0]+240,3)); q[120:-120,120:-120]=t
    q=nd.gaussian_filter(q,(46,46,0)); q=np.asarray(Image.fromarray((np.clip(q/q.max(),0,1)*255).astype('uint8')).resize((q.shape[1]//4,q.shape[0]//4),Image.BICUBIC))/255
    a=q.max(2); save(np.dstack([q/np.maximum(a,.01)[...,None],a]),f'{OUT}/{who}_unleash_light.png')
print('panel',SIZE,'pad',PAD,'glass at',(x0,y0,w,h),'cols',cols,'rows',rows,'sheet',(cols*w,rows*h))
