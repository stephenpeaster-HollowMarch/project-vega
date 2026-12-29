import cv2, numpy as np, os
R=lambda f: cv2.resize(cv2.imread(f+'.jpg'),(1024,1024))
O='/tmp/claude-0/s/083671405296/scratchpad/mockwt/mockups/boss/film/'; os.makedirs(O,exist_ok=True)
def flat(a): # the green is one green everywhere
    f=a.astype(np.float32); d=f[...,1]-np.maximum(f[...,0],f[...,2]); k=np.clip((d-150)/60,0,1)[...,None]; return (f*(1-k)+np.array([0,255,0.])*k).round().astype(np.uint8)
def put(a,s,W,H,ox,oy): # scale about the feet (512,948) to (ox,oy)
    M=np.float32([[s,0,ox-512*s],[0,s,oy-948*s]]); return cv2.warpAffine(a,M,(W,H),flags=cv2.INTER_AREA if s<1 else cv2.INTER_LINEAR,borderValue=(0,255,0))
save=lambda n,a: cv2.imwrite(O+n+'.jpg',a,[cv2.IMWRITE_JPEG_QUALITY,96])
for n in ('kg','k0','k1','k2b','k3','k7'): save(n,flat(R(n)))
kg,k5=flat(R('kg')),flat(R('k5'))
save('chop-guard',put(kg,.71,768,1024,360,994)); save('chop-hit',put(k5,.71,768,1024,360,994)); save('chop-up',flat(R('k4b'))[:,166:934])
save('sweep-guard',put(kg,.89,1024,1024,580,947)); save('sweep-a',flat(R('k6'))); save('sweep-b',flat(R('k8')))



save('wide-roar',put(flat(R('k3')),.72,1024,1024,540,985)); save('wide-guard',put(flat(R('kg')),.72,1024,1024,540,985))
