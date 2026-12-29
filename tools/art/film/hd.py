import cv2, numpy as np, glob, sys
from scipy import ndimage as N
S='work/'; n=sys.argv[1]
hd=cv2.imread(S+f'ideas/neon/{dict(vega="vd7",nyx="nd8")[n]}.jpg').astype(np.float32); W=1024
def key(a,lo=14,hi=70): b,g,r=a[...,0],a[...,1],a[...,2]; return 1-np.clip((g-np.maximum(r,b)-lo)/(hi-lo),0,1)
base=key(hd)
if n=='vega':
    b,g,r=hd[...,0],hd[...,1],hd[...,2]; m=np.ones((W,W),bool); m[295:350,470:560]=((b<60)|(r>g+25))[295:350,470:560]; base=base*m
lab,k=N.label(base>.35); sz=N.sum(base>.35,lab,range(1,k+1)); base*=N.binary_dilation(lab==np.argmax(sz)+1,iterations=2)
F=sorted(glob.glob(S+f'pant/f_{n}/*.png'))[0:106]
dis=cv2.DISOpticalFlow_create(cv2.DISOPTICAL_FLOW_PRESET_MEDIUM); dis.setFinestScale(0); dis.setPatchSize(12); dis.setPatchStride(4)
up=lambda f:cv2.resize(cv2.imread(f),(W,W),interpolation=cv2.INTER_CUBIC).astype(np.float32)
fr=[up(f) for f in F]; first=fr[0]
grey=lambda a:cv2.cvtColor(a.clip(0,255).astype(np.uint8),cv2.COLOR_BGR2GRAY)
soft=cv2.GaussianBlur(hd,(0,0),1.5); Y,X=np.mgrid[0:W,0:W].astype(np.float32)
# colours of the film drift a little: pull them back to the painting
body=base>.9; gain=(hd[body].mean(0)+2)/(first[body].mean(0)+2); print(n,len(F),'gain',gain.round(3))
out=[]; keep=[]
for i,f in enumerate(fr):
    f=(f*gain).clip(0,255); fl=dis.calc(grey(f),grey(soft),None); fl=cv2.GaussianBlur(fl,(0,0),3)
    mx,my=X+fl[...,0],Y+fl[...,1]; w=cv2.remap(hd,mx,my,cv2.INTER_LANCZOS4,borderMode=cv2.BORDER_REPLICATE); wa=cv2.remap(base.astype(np.float32),mx,my,cv2.INTER_LINEAR)
    d=cv2.GaussianBlur(np.abs(cv2.GaussianBlur(w,(0,0),3)-cv2.GaussianBlur(f,(0,0),3)).max(2),(0,0),3); t=1-np.clip((d-14)/22,0,1)
    sharp=f+(f-cv2.GaussianBlur(f,(0,0),2))*.9
    o=w*t[...,None]+sharp*(1-t[...,None]); fa=key(f,16,60); lim=cv2.dilate(wa,np.ones((7,7))); a=np.where(t>.6,wa,np.minimum(fa,lim)); a=cv2.GaussianBlur(a,(0,0),.7)
    g=np.minimum(o[...,1],np.maximum(o[...,0],o[...,2])+4); o[...,1]=np.where(o[...,1]-np.maximum(o[...,0],o[...,2])>4,g,o[...,1])
    out.append(np.dstack([o.clip(0,255),a*255])); keep.append(t[body].mean())
print('painting used',np.round(keep[::6],2)); np.save(S+f'pant/{n}.npy',np.array([cv2.resize(x.round().clip(0,255).astype(np.uint8),(768,768),interpolation=cv2.INTER_AREA) for x in out])); np.save(S+f'pant/{n}_base.npy',np.dstack([hd,base*255]).clip(0,255).astype(np.uint8))
mv=np.abs(np.array([cv2.GaussianBlur(x,(0,0),2).mean(2) for x in fr])-fr[0].mean(2)).max(0)>22; ys,xs=np.where(N.binary_opening(mv,iterations=4)); print('moves x',xs.min(),xs.max(),'y',ys.min(),ys.max())
bg=np.array((60,24,40),np.float32); s=np.zeros((2*500,4*500,3),np.uint8)
for j,i in enumerate((0,7,14,20,27,34,40,47)):
    a=out[i][...,3:]/255; v=(out[i][...,:3]*a+bg*(1-a)).astype(np.uint8); c=v[60:760,330:1030] if n=='vega' else v[60:700,260:900]; s[j//4*500:j//4*500+498,j%4*500:j%4*500+498]=cv2.resize(c,(498,498),interpolation=cv2.INTER_AREA)
cv2.imwrite(S+f'shots/hd_{n}.png',s)
