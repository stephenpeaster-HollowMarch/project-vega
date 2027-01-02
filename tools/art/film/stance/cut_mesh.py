# Cuts a drawing of Vega out of the green. Her jacket is a thin net: the green shines through it and would stay as a yellow rim. That light is the background, not the cloth, so it goes.
import sys, numpy as np
from PIL import Image
from scipy import ndimage as nd
def cut(path):
    a=np.asarray(Image.open(path).convert('RGB')).astype(float); r,g,b=a[...,0],a[...,1],a[...,2]
    ref=np.median(a[-60:-10,-60:-10].reshape(-1,3),0); ex=g-np.maximum(r,b); full=ref[1]-max(ref[0],ref[2])
    al=1-np.clip((ex-full*.18)/(full*.62),0,1)
    lab,n=nd.label(al>.5); big=np.argmax(nd.sum(al>.5,lab,range(1,n+1)))+1; al=al*nd.binary_dilation(lab==big,iterations=3)
    cloth=(r>195)&(g>r*.42)&(g<r*.66)&(b<r*.50); cloth=nd.binary_opening(cloth,iterations=2)
    near=nd.distance_transform_edt(~cloth)<34*a.shape[0]/1024
    spill=near*np.clip((g/np.maximum(r,1)-.76)/.14,0,1)*(r>b*1.25)*(g>70)
    top=np.maximum(r,g*.98); r2=r+(top-r)*spill; g2=g+(top*.56-g)*spill; b2=b+(top*.30-b)*spill
    warm=r2>g2*1.05; cap=np.where(warm,np.minimum(g2,b2+(r2-b2)*.52),np.minimum(g2,np.maximum(r2,b2))); c=np.dstack([r2,cap,b2])
    edge=(al>0)&(al<1); idx=nd.distance_transform_edt(al<.98,return_distances=False,return_indices=True); solid=c[tuple(idx)]; c[edge]=solid[edge]*.8
    return Image.fromarray(np.dstack([np.clip(c,0,255),al*255]).astype('uint8'),'RGBA')
if __name__=='__main__': cut(sys.argv[1]).save(sys.argv[2])
