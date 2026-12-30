# Cuts the drawings out of the green, brings them to one floor, one size, one light, and writes sheet and frames.
import sys,json; sys.path.insert(0,'/tmp/claude-0/s/083671405296/scratchpad/fight')
import numpy as np
from PIL import Image
from scipy import ndimage as nd
S='/tmp/claude-0/s/083671405296/scratchpad/'
def cut(path,apart=0):
    a=np.asarray(Image.open(path).convert('RGB')).astype(float); r,g,b=a[...,0],a[...,1],a[...,2]
    ref=np.median(a[900:1010,900:1010].reshape(-1,3),0)
    ex=g-np.maximum(r,b); full=ref[1]-max(ref[0],ref[2])
    al=1-np.clip((ex-full*.18)/(full*.62),0,1)
    # solid inside, only the outline is soft
    lab,n=nd.label(al>.5); big=np.argmax(nd.sum(al>.5,lab,range(1,n+1)))+1; sizes=nd.sum(al>.5,lab,range(n+1)); keep=(lab==big)|((lab>0)&(sizes[lab]>apart) if apart else False); near=nd.binary_dilation(keep,iterations=3); al=al*near
    # green light in cloth and hair goes: green never more than the warmer of its neighbours
    warm=(r>g*1.05); cap=np.where(warm,np.minimum(g,b+(r-b)*.52),np.minimum(g,np.maximum(r,b))); c=np.dstack([r,cap,b])
    # behind a soft edge the ink of the outline
    edge=(al>0)&(al<1); idx=nd.distance_transform_edt(al<.98,return_distances=False,return_indices=True); solid=c[tuple(idx)]; c[edge]=solid[edge]*.8
    return np.dstack([np.clip(c,0,255),al*255]).astype('uint8')
def feet(im):
    al=im[...,3]>120; ys=np.nonzero(al.any(1))[0]; return ys[0],ys[-1]
def bake(names,folder,out):
    ims=[cut(S+f'fight/{folder}/{n}.jpg') for n in names]; r=[]
    ref=ims[0]; skin=lambda i:(i[...,3]>200)&(i[...,0]>150)&(i[...,0].astype(int)-i[...,2]>50)&(i[...,1]<150)&(i[...,1]>90)
    base=np.median(ref[skin(ref)][:,:3],0); print('skin',base)
    for n,i in zip(names,ims):
        s=np.median(i[skin(i)][:,:3],0); k=np.clip(base/s,.94,1.06); i[...,:3]=np.clip(i[...,:3]*k,0,255).astype('uint8'); t,b=feet(i)
        foot=i[b-60:b+1,:,3]>120; xs=np.nonzero(foot.any(0))[0]; r.append((n,t,b,xs[0],xs[-1])); print(n,'top',t,'floor',b,'feet',xs[0],xs[-1],'tint',np.round(k,3))
    return ims,r
if __name__=='__main__': bake(sys.argv[2].split(','),sys.argv[1],None)
