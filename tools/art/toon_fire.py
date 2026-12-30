# The drawn explosion and the drawn flames (art/effects/toon), cut out of the
# blue and laid out like the sheets they replace.
import numpy as np, subprocess, tempfile, os
from PIL import Image
from scipy import ndimage as nd
R='/home/user/project-vega/'; A=R+'art/effects/toon/'; P=R+'tools/bridge3d/'
def key(im):
    a=np.asarray(im.convert('RGB')).astype(float); r,g,b=a[...,0],a[...,1],a[...,2]; ex=b-np.maximum(r,g); al=1-np.clip((ex-28)/120,0,1)
    b=np.minimum(b,np.maximum(r,g)*1.02+4); c=np.dstack([r,g,b]); soft=al<.97; idx=nd.distance_transform_edt(soft,return_distances=False,return_indices=True); s=c[tuple(idx)]; c[soft]=s[soft]*.92
    return np.dstack([np.clip(c,0,255),al*255])
def size(a,w,h):
    p=np.dstack([a[...,:3]*a[...,3:]/255,a[...,3]]); q=np.dstack([np.asarray(Image.fromarray(p[...,k].astype('float32')).resize((w,h),Image.LANCZOS)) for k in range(4)]); q=np.clip(q,0,255); return np.dstack([np.clip(np.where(q[...,3:]>1,q[...,:3]*255/np.maximum(q[...,3:],1),0),0,255),q[...,3]])
def bleed(o):
    d,i=nd.distance_transform_edt(o[...,3]<3,return_indices=True); c=o[...,:3][tuple(i)]; c[d>10]=0; o[...,:3]=np.where((o[...,3]<3)[...,None],c,o[...,:3]); return o
def main():
    with tempfile.TemporaryDirectory() as t:
        for n in ('rises','fades'): subprocess.run(['ffmpeg','-v','error','-y','-i',A+f'boom-{n}.mp4',f'{t}/{n}%03d.png'],check=True)
        PICKS=[('rises',n) for n in (3,8,14,20,26,32,38,45,54,68)]+[('fades',n) for n in (14,24,32,39,46,54,64,74,84,96)]
        sheet=np.asarray(Image.open(P+'siege.png').convert('RGBA')).astype(float).copy(); C=384; sheet[:1536,:1920]=0
        for k,(n,f) in enumerate(PICKS):
            a=key(Image.open(f'{t}/{n}{f:03d}.png')); w=round(C*.80); q=size(a,w,w); x=k%5*C+(C-w)//2; ground=round(.88*C); y=k//5*C+ground-round(.872*w); top=max(k//5*C,y); sheet[top:y+w,x:x+w]=q[top-y:][:y+w-top]
    Image.fromarray(bleed(sheet).astype('uint8')).save(P+'siege.png',optimize=True)
    # The flamethrower: the sixteen pictures that close to the smoothest loop.
    with tempfile.TemporaryDirectory() as t:
        subprocess.run(['ffmpeg','-v','error','-y','-i',A+'jet.mp4',f'{t}/%03d.png'],check=True); n=len(os.listdir(t)); small=[np.asarray(Image.open(f'{t}/{i+1:03d}.png').convert('RGB').resize((68,120))).astype(float) for i in range(n)]
        cost=lambda s: abs(small[s]-small[s+32]).mean(); s=min(range(8,n-36),key=cost); print('loop from',s,cost(s)); o=np.zeros((1792,1024,4))
        for k in range(16): o[k//4*448:k//4*448+448,k%4*256:k%4*256+256]=size(key(Image.open(f'{t}/{s+k*2+1:03d}.png')),256,448)
    Image.fromarray(bleed(o).astype('uint8')).save(P+'flame.png',optimize=True)
    a=key(Image.open(A+'puffs.jpg')); o=np.zeros((1024,1024,4))
    for k in range(16):
        x,y=k%4*256,k//4*256; c=a[y:y+256,x:x+256]; m=c[...,3]>100; ys,xs=np.nonzero(m); cx,cy=(xs.min()+xs.max())/2,(ys.min()+ys.max())/2; big=max(np.ptp(xs),np.ptp(ys))+8
        # every ball the same width, turning about its middle
        pad=np.zeros((512,512,4)); pad[128:384,128:384]=c; h=big/2; box=pad[int(128+cy-h):int(128+cy+h),int(128+cx-h):int(128+cx+h)]; w=round(222*min(1,.86+.02*k)); o[y+(256-w)//2:y+(256-w)//2+w,x+(256-w)//2:x+(256-w)//2+w]=size(box,w,w)
    Image.fromarray(bleed(o).astype('uint8')).save(P+'puffs_toon.png',optimize=True)
if __name__=="__main__": main()
