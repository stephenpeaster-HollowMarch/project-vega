# A drawing that came with a clear background: closes the pinholes the background remover left in her ink lines and takes the last green out. Nothing is drawn or moved.
import sys, numpy as np
from PIL import Image
from scipy import ndimage as nd
def clean(path,dots=False): # dots=True only for a drawing that really came with black dots beside its outline: in thin hair lines it makes dots instead of taking them away
    a=np.asarray(Image.open(path).convert('RGBA')).astype(float); c,al=a[...,:3].copy(),a[...,3].copy()
    lab,n=nd.label(al>100); big=np.argmax(nd.sum(al>100,lab,range(1,n+1)))+1; al*=nd.binary_dilation(lab==big,iterations=3)
    full=nd.binary_closing(al>100,iterations=3); hole=full&(al<235)&(nd.uniform_filter((al>200).astype(float),9)>.62)
    # A pinhole takes the colour of what is round it, skin from the skin and ink from the ink, so no dotted line stays beside the outline.
    good=((al>=235)&~nd.binary_dilation(hole)).astype(float); w=nd.gaussian_filter(good,1.3); near=np.dstack([nd.gaussian_filter(c[...,i]*good,1.3) for i in range(3)])/np.maximum(w,1e-4)[...,None]
    c[hole]=near[hole]; al[hole]=255
    # Single black dots the background remover set beside the outline, on skin and metal. The net of her jacket consists of dots and keeps them.
    dark=dots&(c.mean(2)<95)&(al>200); spots,m=nd.label(dark,np.ones((3,3))); size=nd.sum(dark,spots,range(m+1)); dot=(spots>0)&(size[spots]<=7)
    for _ in range(2):
        mid=np.dstack([nd.median_filter(np.where(dot,np.nan_to_num(c[...,i]),c[...,i]),5) for i in range(3)]); skin=(mid[...,2]>mid[...,0]*.44)&(mid[...,0]>150)
        c[dot&skin]=mid[dot&skin]
    top=np.maximum(c[...,0],c[...,2]); c[...,1]=np.minimum(c[...,1],top)
    return Image.fromarray(np.dstack([c,al]).clip(0,255).astype('uint8'),'RGBA'), int(hole.sum())
if __name__=='__main__':
    im,n=clean(sys.argv[1],'dots' in sys.argv[3:]); im.save(sys.argv[2]); print('pinholes closed:',n)
