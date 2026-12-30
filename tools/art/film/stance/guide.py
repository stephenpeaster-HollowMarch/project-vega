# Pose guides: body from the film, the real cannon laid over it.
from PIL import Image,ImageDraw,ImageFilter
import numpy as np,sys
S='/tmp/claude-0/s/083671405296/scratchpad/'
G=(1,184,57)
def cut(n):
    a=np.asarray(Image.open(S+'cannonview/%s.png'%n).convert('RGB')).astype(int); g=a[...,1]-np.maximum(a[...,0],a[...,2])
    im=Image.fromarray(np.dstack([a,np.where(g>60,0,255)]).astype('uint8'),'RGBA'); return im
def frame(f,n): return Image.open(S+f'fight/f{f}/{n:03d}.png').convert('RGB').resize((1024,1024),Image.LANCZOS)
def head(im):
    a=np.asarray(im).astype(int); m=(a.min(2)>150)&(a.max(2)-a.min(2)<45); m[600:]=0
    ys,xs=np.nonzero(m); top=np.percentile(ys,.3); k=ys<top+95; return np.median(xs[k]),top
def paste(im,name,at,scale):
    c=cut(name); c=c.resize((round(c.width*scale),round(c.height*scale)),Image.LANCZOS); im.paste(c,(round(at[0]-c.width/2),round(at[1]-c.height/2)),c)
from scipy import ndimage as nd
def guide(f,n,ang,off,scale=.547,erase=True):
    im=frame(f,n); hx,hy=head(im); a=np.asarray(im).astype(int); L=a.max(2); H,W=L.shape; yy,xx=np.mgrid[:H,:W]
    g=a[...,1]-np.maximum(a[...,0],a[...,2])
    if f=='a': zone=(yy<hy+190)&(xx>hx-25)
    else: zone=(yy<hy+260)&((xx>hx+70)|((xx<hx-85)&(yy>hy+70)))
    dark=(L<105)|((a[...,0]>170)&(a[...,2]<70)&(a[...,1]>120))
    jacket=(a[...,0]>150)&(a[...,2]<90)&(a[...,1]<125)&(a[...,0]-a[...,1]>60)
    m=zone&dark&~jacket; m=nd.binary_dilation(nd.binary_opening(m,iterations=2),iterations=5)&zone&~jacket
    a[m]=G; near=m&((xx-hx)**2+((yy-hy-60)/1.05)**2<74**2); a[near]=(205,196,202)
    # green haze of the muzzle flash
    haze=(g>25)&(yy<700); a[haze]=G
    im=Image.fromarray(a.astype('uint8')); paste(im,'c_%d_%d'%ang,(hx+off[0],hy+off[1]),scale); return im
