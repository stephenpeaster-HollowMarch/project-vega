# Packs the painted trails, muzzle flashes and hits (art/effects/gunfire) on one
# sheet. They were painted on black, so black becomes see-through.
from PIL import Image
import numpy as np
from scipy import ndimage as nd
A='/home/user/project-vega/art/effects/gunfire/'; P='/home/user/project-vega/assets/ui/gunfire.png'
def lit(im):
    a=np.asarray(im.convert('RGB')).astype(float); a=np.clip((a-12)*255/243,0,255); al=a.max(2); c=np.where(al[...,None]>0,a/np.maximum(al,1)[...,None]*255,0); return np.dstack([c,al]).astype('uint8')
def fit(a,w,h):
    # colour is weighed by alpha while it shrinks, or dark rims appear
    f=a.astype(float); p=np.dstack([f[...,:3]*f[...,3:]/255,f[...,3]]); q=np.dstack([np.asarray(Image.fromarray(p[...,k].astype('float32')).resize((w,h),Image.LANCZOS)) for k in range(4)]); q=np.clip(q,0,255); c=np.where(q[...,3:]>0,q[...,:3]*255/np.maximum(q[...,3:],1),0); return np.dstack([np.clip(c,0,255),q[...,3]]).astype('uint8')
o=np.zeros((688,1024,4),'uint8')
t=lit(Image.open(A+'trail.jpg')); m=t[...,3]>40; rows=np.convolve(m.sum(1),np.ones(9)/9,'same')>14; lab,n=nd.label(rows); big=sorted(range(1,n+1),key=lambda k:-(lab==k).sum())[:4]; big.sort(key=lambda k:np.nonzero(lab==k)[0][0])
for k,b in enumerate(big):
    ys=np.nonzero(lab==b)[0]; band=t[ys[0]-6:ys[-1]+7]; head=band[...,3]>235; cols=np.nonzero(head.sum(0)>20)[0]; right=min(1023,cols[-1]+34); mid=ys[0]-6+int(np.mean(np.nonzero(head[:,cols[-1]-60:cols[-1]].any(1))[0])); half=92
    cell=np.zeros((2*half,right,4),'uint8'); y0=max(0,mid-half); y1=min(1024,mid+half); src=t[y0:y1,:right].copy(); keep=np.zeros(1024,bool); keep[max(0,ys[0]-6):ys[-1]+7]=True; src[~keep[y0:y1]]=0; cell[y0-(mid-half):y0-(mid-half)+y1-y0]=src
    o[k*96:k*96+96,0:512]=fit(cell,512,96); print('trail',k,ys[0],ys[-1],'head',right,mid)
f=lit(Image.open(A+'flash.jpg'))
for k in range(4): x,y=k%2*512,k//2*512; o[k//2*256:k//2*256+256,512+k%2*256:768+k%2*256]=fit(f[y:y+512,x:x+512],256,256)
h=lit(Image.open(A+'hit.jpg'))
for k in range(6):
    cx,cy=(k%3*2+1)*1024/6,256+k//3*512; q=np.zeros((342,342,4),'uint8'); x0,y0=int(cx-171),int(cy-171); q[:]=h[max(0,y0):y0+342,max(0,x0):max(0,x0)+342] if x0+342<=1024 else np.pad(h[y0:y0+342,x0:1024],((0,0),(0,x0+342-1024),(0,0))); o[516:516+170,k*170:k*170+170]=fit(q,170,170)
Image.fromarray(o).save(P,optimize=True)
g=Image.new('RGB',(1024,688),(190,170,155)); p=Image.fromarray(o); g.paste(p,(0,0),p); g.save('/tmp/claude-0/s/083671405296/scratchpad/shots/look5.png')
