"""The drawn light of the chest: beam (one endless strip of grey steps, coloured in
the game) and firework (cut out). light.py <art/payout> <stage folder>"""
import sys,numpy as np
from PIL import Image
A,O=sys.argv[1:3]
b=np.asarray(Image.open(A+'/beam.jpg').convert('L')).astype(float); cols=np.where(b.mean(0)>40)[0]; b=b[:,cols[0]+3:cols[-1]-2]
H=len(b); n=170; k=np.linspace(0,1,n)[:,None]; k=k*k*(3-2*k); out=b[:H-n].copy(); out[:n]=b[:n]*k+b[H-n:]*(1-k) # the end flows into the beginning
Image.fromarray(out.astype(np.uint8)).resize((256,1024),Image.LANCZOS).save(O+'/chest_beam.png')
f=np.asarray(Image.open(A+'/firework.jpg').convert('RGB')).astype(float)/255; key=np.array([0,.188,1.0])
blue=f[...,2]-np.maximum(f[...,0],f[...,1]*.9); bg=np.sqrt(((f-key)**2).sum(2)); a=np.clip((bg-.10)/.28,0,1)
rgb=np.clip((f-key*(1-a[...,None]))/np.maximum(a[...,None],.05),0,1)
# colour runs a little under the edge, so nothing blue shines through
from scipy.ndimage import distance_transform_edt
ix=distance_transform_edt(a<.9,return_distances=False,return_indices=True); rgb=np.where(a[...,None]<.9,rgb[ix[0],ix[1]],rgb)
im=Image.fromarray((np.concatenate([rgb,a[...,None]],2)*255).astype(np.uint8)); x,y=512,515; r=430; im=im.crop((x-r,y-r,x+r,y+r)).resize((512,512),Image.LANCZOS); im.save(O+'/firework.png'); print('ok',im.size)
