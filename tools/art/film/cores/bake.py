"""Bakes assets/arcade/cores.png (2048 x 512) and assets/arcade/flame.png (1024 x 768).
cores: rows of 128: fire, lightning, rocket core, 16 turning frames each. Last row: the rocket (at 0) and a smoke puff (at 128).
flame: 12 frames of a jet, 4 x 3 cells of 256, the nozzle at the middle of the lower edge.
RED IS FOR DANGER ONLY: the rocket core and the rocket were painted red and are turned green here.
Run from the repository root."""
import subprocess, numpy as np
from PIL import Image
D='tools/art/film/cores/'
def film(f):
    r=subprocess.run(['ffmpeg','-v','error','-i',D+f,'-f','rawvideo','-pix_fmt','rgb24','-'],capture_output=True).stdout
    return np.frombuffer(r,np.uint8).reshape(-1,480,480,3).astype(np.float32)
def matte(p,blue):
    key=np.median(p[4:24,4:60].reshape(-1,3),0)
    if blue: s=p[...,2]-np.maximum(p[...,0],p[...,1]); full=key[2]-max(key[0],key[1])
    else: s=p[...,0]-np.maximum(p[...,1],p[...,2]); full=key[0]-max(key[1],key[2])
    a=1-np.clip(np.clip(s,0,None)/full*1.08-.05,0,1); c=(p-(1-a)[...,None]*key)/np.maximum(a,.06)[...,None]
    if blue: c[...,2]=np.minimum(c[...,2],np.maximum(c[...,0],c[...,1]))
    else: c[...,0]=np.minimum(c[...,0],np.maximum(c[...,1],c[...,2]))
    return np.dstack([c.clip(0,255),a*255])
def green(q):
    r,g,b=q[...,0],q[...,1],q[...,2]; k=np.clip((r-np.maximum(g,b))/40,0,1)*np.clip((r*.93-np.maximum(g,b))/(r*.08+1),0,1)
    o=q.copy(); lo=np.minimum(g,b); o[...,0]=r*(1-k)+(lo+(r-lo)*.10)*k; o[...,1]=g*(1-k)+np.minimum(255,r*1.02)*k; o[...,2]=b*(1-k)+(lo+(r-lo)*.40)*k; return o
def small(q,w,h):
    a=q[...,3:]/255; p=np.dstack([q[...,:3]*a,q[...,3:]]); r=np.dstack([np.asarray(Image.fromarray(p[...,k].astype(np.float32)).resize((w,h),Image.LANCZOS)) for k in range(4)]).clip(0,255)
    z=np.maximum(r[...,3:]/255,1/255); r=np.dstack([(r[...,:3]/z).clip(0,255),r[...,3:]]); r[r[...,3]<4]=0; return r.astype(np.uint8)
out=np.zeros((512,2048,4),np.uint8)
for row,(f,blue) in enumerate((('fire.mp4',True),('bolt.mp4',False),('rockets.mp4',True))):
    v=film(f)[:102]; m=[matte(v[round(k*101/16)],blue) for k in range(16)]; al=np.max([q[...,3] for q in m],0); ys,xs=np.where(al>90); cx,cy=(xs.min()+xs.max())/2,(ys.min()+ys.max())/2; half=max(ys.max()-ys.min(),xs.max()-xs.min())/2*1.05
    for k,q in enumerate(m):
        c=q[int(cy-half):int(cy+half),int(cx-half):int(cx+half)]; out[row*128+2:row*128+126,k*128+2:k*128+126]=small(green(c) if row==2 else c,124,124)
r=matte(np.asarray(Image.open(D+'rocket.jpg').convert('RGB')).astype(np.float32),True); h=r.shape[0]; body=r.copy(); lim=int(h*.70); body[:lim]=green(r[:lim]); ys,xs=np.where(body[...,3]>90); m0=(xs.min()+xs.max())//2; hh=(ys.max()-ys.min())//2+8; cy=(ys.min()+ys.max())//2; pad=np.zeros((2*hh,2*hh,4),np.float32); w0=min(hh,m0); pad[:]=0; src=body[max(0,cy-hh):cy+hh,m0-w0:m0+w0]; pad[:src.shape[0],hh-w0:hh-w0+src.shape[1]]=src; out[386:510,2:126]=small(pad,124,124)
s=np.asarray(Image.open('tools/bridge3d/siege.png').convert('RGBA')).astype(np.float32)[1530:1864,925:1275]; out[386:510,130:254]=small(s,124,124)
Image.fromarray(out).save('assets/arcade/cores.png')
v=film('flame.mp4'); t=v[:,::4,::4].mean(3); best=None
for L in range(12,34):
    for i in range(44,len(v)-L-1):
        e=np.abs(t[i+L]-t[i]).mean()
        if best is None or e<best[0]: best=(e,i,L)
_,i,L=best; print('flame loop',best); fl=np.zeros((768,1024,4),np.uint8)
for k in range(12):
    p=v[i+round(k*L/12)]; a=np.clip((p.max(2)-14)/120,0,1); y=np.linspace(0,1,480)[:,None]; x=np.abs(np.linspace(-1,1,480))[None]; a=a*np.clip(y/.22,0,1)*np.clip((1-x)/.16,0,1); q=np.dstack([(p/np.maximum(a,.25)[...,None]).clip(0,255) if False else p,a*255])
    c=small(q[:462],254,254); fl[k//4*256+1:k//4*256+255,k%4*256+1:k%4*256+255]=c
Image.fromarray(fl).save('assets/arcade/flame.png')
