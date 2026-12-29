import cv2, numpy as np, glob, sys, subprocess
from scipy import ndimage as N
from multiprocessing import Pool
S='work/'; W=768
def fill(rgb,a):
    m=(a>.95).astype(np.float32); c=rgb*m[...,None]; out=np.zeros_like(rgb); left=np.ones(a.shape,np.float32)
    for s in (2,6,20,80):
        w=cv2.GaussianBlur(m,(0,0),s); v=cv2.GaussianBlur(c,(0,0),s)/np.maximum(w,1e-4)[...,None]; k=np.clip(w*30,0,1)*left; out+=v*k[...,None]; left-=k
    out+=left[...,None]*40; return rgb*(a[...,None])+out*(1-a[...,None])
def work(j):
    f,gain,clean=j
    if isinstance(f,str):
        x=cv2.imread(f).astype(np.float32); b,g,r=x[...,0],x[...,1],x[...,2]; a=1-np.clip((g-np.maximum(r,b)-16)/52,0,1)
        lab,k=N.label(a>.4); sz=N.sum(a>.4,lab,range(1,k+1)); keep=np.isin(lab,1+np.where(sz>900)[0]); a=a*N.binary_dilation(keep,iterations=2)
        x[...,1]=np.minimum(g,np.maximum(r,b)+3); x=(x*gain).clip(0,255); x=x+(x-cv2.GaussianBlur(x,(0,0),1.2))*.55; a=cv2.GaussianBlur(a.astype(np.float32),(0,0),.5)
        a=np.clip((a-.12)/.80,0,1)
    else: x=f[...,:3].astype(np.float32); a=np.clip((f[...,3]/255.-.06)/.9,0,1).astype(np.float32)
    o=np.zeros((W+W//2,W,3),np.uint8); o[:W]=fill(x.clip(0,255),a).clip(0,255); o[W:,:W//2]=(cv2.resize(a,(W//2,W//2),interpolation=cv2.INTER_AREA)*255)[...,None]; return o
def gain_for(n,first):
    hd=cv2.resize(cv2.imread(S+f'mockwt/mockups/down-keys/{n}-a.jpg'),(W,W),interpolation=cv2.INTER_AREA).astype(np.float32); f=cv2.imread(first).astype(np.float32); m=(hd[...,1]-np.maximum(hd[...,0],hd[...,2]))<5; m=N.binary_erosion(m,iterations=4); g=(hd[m].mean(0)+2)/(f[m].mean(0)+2); print(n,g.round(3)); return g
if __name__=='__main__':
    n=sys.argv[1]; fps=sys.argv[2]; a,b=int(sys.argv[3]),int(sys.argv[4])
    if '_' in n:
        F=sorted(glob.glob(S+f'pant/f_{n}/*.png')); g=gain_for(n.replace('_','-'),F[0]); jobs=[(f,g,1) for f in F[a:b]]
    else: jobs=[(x,None,0) for x in np.load(S+f'pant/{n}.npy')[a:b]]
    name={'_':n,'':n+'_pant'}['_' if '_' in n else '']; out=f'assets/arcade/{name}.ogv'
    p=subprocess.Popen(['ffmpeg','-y','-v','error','-f','rawvideo','-pix_fmt','bgr24','-s',f'{W}x{W+W//2}','-r',fps,'-i','-','-c:v','libtheora','-q:v','5','-g','24','-pix_fmt','yuv420p','-an',out],stdin=subprocess.PIPE)
    with Pool(4) as pool:
        for i,o in enumerate(pool.imap(work,jobs,chunksize=2)):
            p.stdin.write(o.tobytes())
            if i==len(jobs)//2: cv2.imwrite(S+f'shots/enc_{n}.png',o)
    p.stdin.close(); p.wait(); import os; print(name,len(jobs),os.path.getsize(out)//1024,'KB')
