# A drawing that came with a clear background: closes the pinholes the background remover left in her ink lines and takes the last green out. Nothing is drawn or moved.
import sys, numpy as np
from PIL import Image
from scipy import ndimage as nd
def clean(path):
    a=np.asarray(Image.open(path).convert('RGBA')).astype(float); c,al=a[...,:3].copy(),a[...,3].copy()
    lab,n=nd.label(al>100); big=np.argmax(nd.sum(al>100,lab,range(1,n+1)))+1; al*=nd.binary_dilation(lab==big,iterations=3)
    full=nd.binary_closing(al>100,iterations=3); hole=full&(al<235)&(nd.uniform_filter((al>200).astype(float),9)>.62)
    idx=nd.distance_transform_edt(~(al>=235),return_distances=False,return_indices=True); near=c[tuple(idx)]
    c[hole]=near[hole]*.55; al[hole]=255
    top=np.maximum(c[...,0],c[...,2]); c[...,1]=np.minimum(c[...,1],top)
    return Image.fromarray(np.dstack([c,al]).clip(0,255).astype('uint8'),'RGBA'), int(hole.sum())
if __name__=='__main__':
    im,n=clean(sys.argv[1]); im.save(sys.argv[2]); print('pinholes closed:',n)
