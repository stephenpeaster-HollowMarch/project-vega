"""Every cut-out picture of his films twice as large and really sharp (Stephen, December 31: he looked blurred in the
sweep). In those films he was only 390 pixels tall. Real-ESRGAN animevideov3 (BSD, made for cartoon films), on the CPU,
0.7 s a picture. hd.py <clip> ... : work/done/<clip>/NNN.png -> work/done_hd/<clip>/NNN.png"""
import sys,os,glob,cv2,numpy as np,onnxruntime as ort
from multiprocessing import Pool
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import bake
D=bake.D; NET=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','esr-animevideov3.onnx'); net=None
def grow(rgb):
    global net
    if net is None:
        o=ort.SessionOptions(); o.intra_op_num_threads=1; net=ort.InferenceSession(NET,o,providers=['CPUExecutionProvider'])
    o=net.run(None,{'in':(rgb[...,::-1]/255.).transpose(2,0,1)[None].astype(np.float32)})[0][0].transpose(1,2,0)[...,::-1]
    return cv2.resize((o.clip(0,1)*255).astype(np.float32),(rgb.shape[1]*2,rgb.shape[0]*2),interpolation=cv2.INTER_AREA)
def one(j):
    p,i=j; out=D+'done_hd/%s/%03d.png'%(p,i)
    if os.path.exists(out): return 0
    x=cv2.imread(D+'done/%s/%03d.png'%(p,i),-1)
    if x is None: return 0
    a=x[...,3].astype(np.float32)/255; y=np.where((a>.05).any(1))[0]; c=np.where((a>.05).any(0))[0]; h,w=a.shape
    t,b,l,r=max(0,y[0]-12),min(h,y[-1]+13),max(0,c[0]-12),min(w,c[-1]+13); q=x[t:b,l:r,:3].astype(np.float32); m=a[t:b,l:r]
    ground=bake.fill(q,np.where(m>.95,1,0).astype(np.float32)) # his colours run on past his edge, so no dark rim is drawn
    rgb=grow(ground); al=grow(np.repeat(m[...,None]*255,3,axis=2)).mean(axis=2); al=np.clip((al-14)/228*255,0,255)
    full=np.zeros((h*2,w*2,4),np.uint8); full[t*2:b*2,l*2:r*2]=np.dstack([rgb,al]).clip(0,255).astype(np.uint8)
    os.makedirs(os.path.dirname(out),exist_ok=True); cv2.imwrite(out,full); return 1
if __name__=='__main__':
    import armed
    clips=set(sys.argv[1:]); jobs=sorted({(p,i) for n in armed.C for (p,i) in armed.C[n] if not clips or p in clips}); print(len(jobs),flush=True)
    with Pool(3) as z:
        n=0
        for k in z.imap_unordered(one,jobs):
            n+=1
            if n%40==0: print(n,flush=True)
    print('done',flush=True)
