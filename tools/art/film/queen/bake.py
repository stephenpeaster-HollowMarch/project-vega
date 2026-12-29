"""Cuts the Queen's filmed effects into tools/bridge3d/hive.png (2048 x 1024).
usage: bake.py <folder with splash.mp4 blob.mp4 drone.mp4> <front picture of her model>"""
import subprocess, sys, numpy as np
from PIL import Image
D,FRONT=sys.argv[1],sys.argv[2]
def film(f):
    r=subprocess.run(['ffmpeg','-v','error','-i',f'{D}/{f}','-f','rawvideo','-pix_fmt','rgb24','-'],capture_output=True).stdout
    return np.frombuffer(r,np.uint8).reshape(-1,480,480,3).astype(np.float32)
def from_black(p):
    m=p.max(2); a=np.clip((m-10)/88,0,1); return np.dstack([np.clip(p/np.maximum(a,.02)[...,None],0,255),a*255])
def from_orange(p,key):
    spill=np.clip(p[...,0]-np.maximum(p[...,1],p[...,2]),0,None); a=1-np.clip(spill/(key[0]-key[1])*1.06-.03,0,1)
    c=(p-(1-a)[...,None]*key)/np.maximum(a,.05)[...,None]; c[...,0]=np.minimum(c[...,0],np.maximum(c[...,1],c[...,2])*1.02); return np.dstack([np.clip(c,0,255),a*255])
sheet=np.zeros((1024,2048,4),np.uint8)
def put(q,box,x,y,w,h):
    x0,y0,x1,y1=box; c=q[y0:y1,x0:x1]; a=c[...,3:]/255; pre=np.dstack([c[...,:3]*a,c[...,3:]]).clip(0,255)
    L=[np.asarray(Image.fromarray(pre[...,i].astype(np.float32)).resize((w-4,h-4),Image.LANCZOS)) for i in range(4)]; r=np.dstack(L).clip(0,255); al=np.maximum(r[...,3:]/255,1/255)
    r=np.dstack([(r[...,:3]/al).clip(0,255),r[...,3:]]); r[r[...,3]<3]=0; sheet[y+2:y+h-2,x+2:x+w-2]=r.astype(np.uint8)
s=film('splash.mp4'); pick=[0,2,5,9,13,17,20,23,26,29,32,36]+[50,57,64,71,78,85,92,99]
for i,n in enumerate(pick): put(from_black(s[n]),(4,40,476,408),(i%8)*256,(i//8)*200,256,200)
d=film('drone.mp4'); key=np.median(d[:,4:30,4:30].reshape(-1,3),0); print('key',key)
for i in range(8): put(from_orange(d[4+i],key),(0,20,480,460),i*180,600,180,166)
b=film('blob.mp4')
for i in range(8): put(from_black(b[2+i*3]),(150,0,330,460),1440+i*72,600,72,184)
f=np.asarray(Image.open(FRONT).convert('RGB')).astype(np.float32); H,W,_=f.shape; f=f[(H-W)//2:(H+W)//2]; bg=f[4,4]; a=np.clip(np.abs(f-bg).max(2)/40,0,1)
put(np.dstack([np.zeros_like(f),a*255]),(0,0,W,W),0,800,220,220)
im=Image.fromarray(sheet); im.save('tools/bridge3d/hive.png'); print(im.size)
bgc=Image.new('RGBA',im.size,(150,140,130,255)); bgc.alpha_composite(im); bgc.convert('RGB').save(sys.argv[3])
