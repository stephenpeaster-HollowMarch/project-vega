"""Select screen: the filmed idle of each heroine as assets/arcade/<name>_idle.ogv,
the picture on top, her outline below at half size (src/reel.gdshader).
bake.py <folder with vega/ and nyx/ frames>. Run from the repository root."""
import cv2, numpy as np, glob, sys, subprocess, os
from multiprocessing import Pool
from scipy import ndimage as N
D=sys.argv[1]; W,H=576,736
sheet=cv2.imread('assets/arcade/select.png',cv2.IMREAD_UNCHANGED)
# Vega's blink at double speed. Nyx kept her eyes shut too long: her film runs to
# the moment they close and back, then the other half the same way.
ORDER={'vega':list(range(0,70))+list(range(70,87,2))+list(range(87,106)),'nyx':list(range(0,36))+list(range(34,0,-1))+list(range(106,87,-1))+list(range(89,106))}
def cell(f): x0,y0,w,h=34.6,75.1,700.4,895.4; return cv2.warpAffine(f,np.float32([[W/w,0,-x0*W/w],[0,H/h,-y0*H/h]]),(W,H),flags=cv2.INTER_AREA if W<w else cv2.INTER_CUBIC)
def cut(j):
    f,gain=j; x=cv2.imread(f).astype(np.float32); b,g,r=x[...,0],x[...,1],x[...,2]; a=1-np.clip((g-np.maximum(r,b)-16)/60,0,1)
    lab,k=N.label(a>.4); sz=N.sum(a>.4,lab,range(1,k+1)); a=a*N.binary_dilation(lab==1+np.argmax(sz),iterations=3)
    x[...,1]=np.minimum(g,np.maximum(r,b)+3); x=(x*gain).clip(0,255); x=(x+(x-cv2.GaussianBlur(x,(0,0),1.1))*.45).clip(0,255)
    a=np.clip((a-.10)/.82,0,1).astype(np.float32); m=(a>.95).astype(np.float32); c=x*m[...,None]; o=np.zeros_like(x); left=np.ones(a.shape,np.float32)
    for s in (2,6,20,80):
        w=cv2.GaussianBlur(m,(0,0),s); v=cv2.GaussianBlur(c,(0,0),s)/np.maximum(w,1e-4)[...,None]; k2=np.clip(w*30,0,1)*left; o+=v*k2[...,None]; left-=k2
    x=x*a[...,None]+o*(1-a[...,None]); out=np.zeros((H+H//2,W,3),np.uint8); out[:H]=cell(x).clip(0,255); out[H:,:W//2]=(cv2.resize(cell(a),(W//2,H//2),interpolation=cv2.INTER_AREA).clip(0,1)*255)[...,None]; return out
if __name__=='__main__':
    for i,n in enumerate(('vega','nyx')):
        F=sorted(glob.glob(f'{D}/{n}/*.png')); art=cv2.resize(sheet[0:900,i*704:i*704+704],(W,H),interpolation=cv2.INTER_AREA).astype(np.float32); first=cell(cv2.imread(F[0])).astype(np.float32)
        m=N.binary_erosion(art[...,3]>250,iterations=5); gain=(art[...,:3][m].mean(0)+2)/(first[m].mean(0)+2); print(n,'gain',gain.round(3))
        # does the film stand exactly where the painting stands
        g=lambda q:cv2.cvtColor((q*m[...,None]).clip(0,255).astype(np.uint8),cv2.COLOR_BGR2GRAY).astype(np.float32); print('shift',np.round(cv2.phaseCorrelate(g(art[...,:3]),g(first*gain))[0],2))
        jobs=[(F[k],gain) for k in ORDER[n]]; out=f'assets/arcade/{n}_idle.ogv'
        p=subprocess.Popen(['ffmpeg','-y','-v','error','-f','rawvideo','-pix_fmt','bgr24','-s',f'{W}x{H+H//2}','-r','24','-i','-','-c:v','libtheora','-q:v','6','-g','24','-pix_fmt','yuv420p','-an',out],stdin=subprocess.PIPE)
        with Pool(4) as pool:
            for k,o in enumerate(pool.imap(cut,jobs,chunksize=4)):
                p.stdin.write(o.tobytes())
                if k in (0,20,40): cv2.imwrite(f'{D}/{n}_{k}.png',o)
        p.stdin.close(); p.wait(); print(out,len(jobs),os.path.getsize(out)//1024,'KB')
