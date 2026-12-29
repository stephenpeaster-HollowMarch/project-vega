"""Cuts the filmed enemies of wave 2 and 3 into sheets.
  tools/bridge3d/march2.png, march3.png   the crowd: 8 running frames of 192 x 256, soles 9.4% above the lower edge
  tools/bridge3d/troops.png               2048 x 1024, a row of 8 frames of 256 x 256 each: crawler, wasp, brute, racer
usage: bake.py <folder with the films> [preview.png]"""
import subprocess, sys, numpy as np
from PIL import Image
D=sys.argv[1]
def film(f):
    r=subprocess.run(['ffmpeg','-v','error','-i',f'{D}/{f}.mp4','-f','rawvideo','-pix_fmt','rgb24','-'],capture_output=True).stdout
    return np.frombuffer(r,np.uint8).reshape(-1,480,480,3).astype(np.float32)
def matte(p,blue):
    key=np.median(np.concatenate([p[4:20,4:60].reshape(-1,3),p[4:20,-60:-4].reshape(-1,3)]),0)
    if blue: spill=p[...,2]-np.maximum(p[...,0],p[...,1]); full=key[2]-max(key[0],key[1])
    else: spill=p[...,0]-np.maximum(p[...,1],p[...,2]); full=key[0]-max(key[1],key[2])
    a=1-np.clip(np.clip(spill,0,None)/full*1.08-.05,0,1); c=(p-(1-a)[...,None]*key)/np.maximum(a,.06)[...,None]
    if blue: c[...,2]=np.minimum(c[...,2],np.maximum(c[...,0],c[...,1])*1.04+3)
    else: c[...,0]=np.minimum(c[...,0],np.maximum(c[...,1],c[...,2])*1.04+3)
    return np.dstack([c.clip(0,255),a*255])
def loop(f,lo,span):
    # one whole stride: the stretch whose end runs best into its beginning, and that moves enough in between
    s=f[:,::5,::5].mean(3); best=None
    for L in range(*span):
        for i in range(lo,len(f)-L-2):
            seam=np.abs(s[i+L]-s[i]).mean()+np.abs(s[i+L+1]-s[i+1]).mean(); mid=np.abs(s[i+L//2]-s[i]).mean(); score=seam/(mid+1.0)
            if best is None or score<best[0]: best=(score,i,L)
    print('  loop',best); _,i,L=best; return [i+round(k*L/8) for k in range(8)]
def cut(name,blue,cw,ch,foot,lo=18,span=(12,34),fill=.96,room=.97):
    f=film(name); m=[matte(f[n],blue) for n in loop(f,lo,span)]; 
    for q in m: q[...,3]*=np.clip((np.arange(480)-2)/20,0,1)[:,None] # smoke ends softly at the picture's edge
    al=np.max([q[...,3] for q in m],0); al[:3]=0; ys,xs=np.where(al>90); x0,x1,y0,y1=xs.min(),xs.max(),ys.min(),ys.max()
    k=min(cw*fill/(x1-x0),(ch*(room-foot))/(y1-y0)); cx=(x0+x1)/2; print(name,'box',x0,x1,y0,y1,'scale',round(k,3)); out=np.zeros((ch,cw*8,4),np.uint8)
    for i,q in enumerate(m):
        a=q[...,3:]/255; pre=np.dstack([q[...,:3]*a,q[...,3:]]); w,h=round(480*k),round(480*k)
        r=np.dstack([np.asarray(Image.fromarray(pre[...,c].astype(np.float32)).resize((w,h),Image.LANCZOS)) for c in range(4)]).clip(0,255); z=np.maximum(r[...,3:]/255,1/255); r=np.dstack([(r[...,:3]/z).clip(0,255),r[...,3:]]); r[r[...,3]<4]=0
        ox=round(cw/2-cx*k); oy=round(ch*(1-foot)-y1*k)
        for sy in range(max(0,-oy),min(h,ch-oy-1)): 
            sx0=max(0,1-ox); sx1=min(w,cw-1-ox); out[sy+oy,i*cw+ox+sx0:i*cw+ox+sx1]=r[sy,sx0:sx1]
    return out.astype(np.uint8)
T='tools/bridge3d/'
a=cut('mantis',False,192,256,.094,room=.795); b=cut('worker',True,192,256,.094,room=.795); Image.fromarray(a).save(T+'march2.png'); Image.fromarray(b).save(T+'march3.png')
rows=[cut('crawler',False,256,256,.05,span=(14,44)),cut('wasp',False,256,256,.05,span=(6,20)),cut('brute',True,256,256,.05,span=(18,50)),cut('racer',True,256,256,.05,span=(6,24))]
t=np.vstack(rows); Image.fromarray(t).save(T+'troops.png')
if len(sys.argv)>2:
    p=Image.new('RGBA',(2048,256*6),(150,140,130,255)); p.alpha_composite(Image.fromarray(a),(0,0)); p.alpha_composite(Image.fromarray(b),(0,256)); p.alpha_composite(Image.fromarray(t),(0,512)); p.convert('RGB').save(sys.argv[2])
