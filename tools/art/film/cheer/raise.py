# The soldiers' cheer gets a third row: one pose on the way up (and down) for each of the two cheers, drawn new, January 1. Run once after bake.py
import numpy as np
from PIL import Image
from scipy import ndimage as nd
R='/home/user/project-vega/'; f=R+'tools/bridge3d/allies_cheer.png'; s=np.asarray(Image.open(f).convert('RGBA')); out=np.zeros((2304,2304,4),'uint8'); out[:768]=s[:768]
NAMES=('raise-fist','raise-clap','brake') # the third: his last step out of the run, one foot still in the air, before the cheer after Continue
for k,n in enumerate(NAMES):
    a=np.asarray(Image.open(R+f'art/characters/soldier/{n}.jpg').convert('RGB').resize((1024,1024))).astype(float); r,g,b=a[...,0],a[...,1],a[...,2]; G=np.median(a[:30].reshape(-1,3),0)
    al=1-np.clip(((g-np.maximum(r,b))/(G[1]-max(G[0],G[2]))-.12)/.6,0,1); lab,m=nd.label(al>.5); size=nd.sum(al>.5,lab,range(m+1)); al*=nd.binary_dilation(lab==size.argmax(),iterations=3)
    c=np.dstack([r,np.minimum(g,np.maximum(r,b)*.98),b]); idx=nd.distance_transform_edt(al<.97,return_distances=False,return_indices=True); e=(al<.97); c[e]=c[tuple(idx)][e]*.8
    j=min(k,1); ref=s[384*j:384*j+384,:288]; rgb=np.asarray(Image.fromarray(np.clip(c,0,255).astype('uint8')[:,128:896]).resize((288,384),Image.LANCZOS)).astype(float); x=np.asarray(Image.fromarray((al*255).astype('uint8')[:,128:896]).resize((288,384),Image.LANCZOS))
    gain=ref[ref[...,3]>250][:,:3].mean(0)/rgb[x>250].mean(0); out[768:1152,288*k:288*k+288]=np.dstack([np.clip(rgb*gain,0,255),x]).astype('uint8'); print(n,gain.round(2))
Image.fromarray(out).save(f,optimize=True)
