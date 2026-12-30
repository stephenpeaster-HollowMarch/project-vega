# How large she is in the clips of the down screen, measured against the sitting one.
# Needs the first pictures as D/<who>_<clip>/000.png.
import numpy as np
from PIL import Image
from scipy.optimize import minimize
from scipy import ndimage as nd
D='/tmp/claude-0/s/083671405296/scratchpad/reel/'
def load(w,a,n):
    m=Image.open(D+'%s_%s/%03d.png'%(w,a,n)); W=m.width; h=int(m.height*2/3)
    c=np.asarray(m.convert('RGB').crop((0,0,W,h)).resize((256,256),Image.LANCZOS)).astype(float); al=np.asarray(m.convert('L').crop((0,h,W//2,m.height)).resize((256,256),Image.LANCZOS)).astype(float)/255
    return c*al[...,None],al
def fit(A,B,box=None):
    # scale s and shift so that B(s*p+t) looks like A(p); all in parts of the picture
    best=None
    a,wa=A; b,wb=B
    y,x=np.mgrid[0:256,0:256]/256.0
    def warp(p):
        s,tx,ty=p; co=[(y*s+ty)*256,(x*s+tx)*256]
        return np.dstack([nd.map_coordinates(b[...,k],co,order=1,mode='constant') for k in range(3)])
    def cost(p): return np.abs(warp(p)-a).mean()
    for s in np.arange(.6,1.6,.05):
        for tx in np.arange(-.4,.41,.1):
            for ty in np.arange(-.4,.41,.1):
                co=[(y[::4,::4]*s+ty)*256,(x[::4,::4]*s+tx)*256]; w=np.dstack([nd.map_coordinates(b[...,k],co,order=0,mode='constant') for k in range(3)]); c=np.abs(w-a[::4,::4]).mean()
                if best is None or c<best[0]: best=(c,(s,tx,ty))
    r=minimize(cost,best[1],method='Nelder-Mead',options={'xatol':1e-3,'fatol':1e-3,'maxiter':250,'initial_simplex':[best[1],(best[1][0]+.04,)+best[1][1:],(best[1][0],best[1][1]+.03,best[1][2]),(best[1][0],best[1][1],best[1][2]+.03)]})
    return [round(float(v),4) for v in r.x],round(r.fun,2)
if __name__=="__main__":
  pass
for w in ('vega','nyx'):
    A=load(w,"pant",0)
    for a in ('rise','sulk'):
        print(w,a,[ (n,)+tuple(fit(A,load(w,a,n))) for n in (0,)])
