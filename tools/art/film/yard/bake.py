"""Cuts the Thresher's filmed effects into tools/bridge3d/yard.png (2048 x 1024).
usage: bake.py <folder with fire.mp4 jet.mp4 sparks.mp4 blade.jpg> [preview.png]"""
import subprocess, sys, numpy as np
from PIL import Image
D=sys.argv[1]
def film(f):
    r=subprocess.run(['ffmpeg','-v','error','-i',f'{D}/{f}','-f','rawvideo','-pix_fmt','rgb24','-'],capture_output=True).stdout
    return np.frombuffer(r,np.uint8).reshape(-1,480,480,3).astype(np.float32)
def from_black(p,full=100): m=p.max(2); a=np.clip((m-9)/full,0,1); return np.dstack([np.clip(p/np.maximum(a,.02)[...,None],0,255),a*255])
sheet=np.zeros((1024,2048,4),np.uint8)
def put(q,box,x,y,w,h):
    x0,y0,x1,y1=box; c=q[y0:y1,x0:x1]; a=c[...,3:]/255; pre=np.dstack([c[...,:3]*a,c[...,3:]]).clip(0,255)
    r=np.dstack([np.asarray(Image.fromarray(pre[...,i].astype(np.float32)).resize((w-4,h-4),Image.LANCZOS)) for i in range(4)]).clip(0,255); al=np.maximum(r[...,3:]/255,1/255)
    r=np.dstack([(r[...,:3]/al).clip(0,255),r[...,3:]]); r[r[...,3]<3]=0; sheet[y+2:y+h-2,x+2:x+w-2]=r.astype(np.uint8)
def loop(f,n,step,lo):
    # the stretch whose end runs most smoothly into its beginning
    s=f[:,::6,::6].mean(3); L=n*step; e=[(np.abs(s[i+L]-s[i]).mean(),i) for i in range(lo,len(f)-L-1)]; i=min(e)[1]; print('loop',i,i+L); return [i+k*step for k in range(n)]
f=film('fire.mp4')
foot=np.ones((480,480,1),np.float32); foot[:,:,0]*=np.clip((340-np.arange(480))/26,0,1)[:,None] # no straight edge on the road
for i,n in enumerate(loop(f,12,3,20)): q=from_black(f[n]); q[...,3:]*=foot; put(q,(2,70,478,342),(i%6)*320,(i//6)*184,320,184)
j=film('jet.mp4')
for i,n in enumerate(loop(j,8,3,20)): put(from_black(j[n]),(40,14,440,474),i*200,368,200,230)
s=film('sparks.mp4')
for i,n in enumerate(loop(s,8,2,10)): put(from_black(s[n],215),(4,30,476,440),i*200,598,200,174)
b=np.asarray(Image.open(f'{D}/blade.jpg').convert('RGB')).astype(np.float32); g=np.clip((b[...,1]-np.maximum(b[...,0],b[...,2]))/110,0,1); b[...,1]=np.minimum(b[...,1],np.maximum(b[...,0],b[...,2])*1.03)
a=1-np.clip(g*1.3-.12,0,1); ys,xs=np.where(a>.5); cx,cy=(xs.min()+xs.max())/2,(ys.min()+ys.max())/2; r=max(xs.max()-xs.min(),ys.max()-ys.min())/2*1.01; print('blade',cx,cy,r)
P=60; q=np.pad(np.dstack([b,a*255]),((P,P),(P,P),(0,0))); q[...,3][:P]=0
put(q,(int(cx+P-r),int(cy+P-r),int(cx+P+r),int(cy+P+r)),1624,368,424,424)
im=Image.fromarray(sheet); im.save('tools/bridge3d/yard.png')
if len(sys.argv)>2: p=Image.new('RGBA',im.size,(120,125,135,255)); p.alpha_composite(im); p.convert('RGB').save(sys.argv[2])
