# Beam, flare, hit and shell of the special soldiers, cut from
# art/effects/toon/heavies.jpg. The beam runs through the whole width and repeats.
import cv2,numpy as np,os
R=os.path.dirname(os.path.abspath(__file__))+'/../../'
a=cv2.resize(cv2.imread(R+'art/effects/toon/heavies.jpg'),(1024,1024)).astype(np.float32); b,g,r=a[...,0],a[...,1],a[...,2]
mx=np.maximum(b,r); al=1-np.clip((g-mx-14)/90,0,1); al=np.clip((al-.15)/.75,0,1); c=np.dstack([b,np.minimum(g,mx*1.04),r])
m=(al>.95).astype(np.float32); f=np.zeros_like(c); left=np.ones_like(m)
for s in (2,6,20):
    w=cv2.GaussianBlur(m,(0,0),s); v=cv2.GaussianBlur(c*m[...,None],(0,0),s)/np.maximum(w,1e-4)[...,None]; k=np.clip(w*30,0,1)*left; f+=v*k[...,None]; left-=k
o=np.dstack([np.where(al[...,None]>.95,c,f),al*255])
beam=o[188:428]; n=64 # the last pictures of the strip melt into its beginning
t=np.linspace(0,1,n)[None,:,None]; loop=beam[:,:1024-n].copy(); loop[:,:n]=beam[:,1024-n:]*(1-t)+loop[:,:n]*t
sheet=np.zeros((512,1024,4),np.float32); sheet[:240]=cv2.resize(loop,(1024,240),interpolation=cv2.INTER_AREA)
for i,(x,y,w) in enumerate(((188,724,290),(538,735,360),(864,716,306))):
    p=o[y-w//2:y+w//2,x-w//2:min(1024,x+w//2)]; sheet[256:512,i*256:i*256+256]=cv2.warpAffine(p,np.float32([[250/w,0,3],[0,250/w,3]]),(256,256),flags=cv2.INTER_AREA)
cv2.imwrite(R+'tools/bridge3d/heavies.png',sheet.clip(0,255).astype(np.uint8),[cv2.IMWRITE_PNG_COMPRESSION,9])
