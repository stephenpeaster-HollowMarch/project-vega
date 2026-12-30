# What happens around the UNLEASH button when it is full: drawn lightning,
# and the shape of its glass. Sources in art/effects/unleash.
import numpy as np, subprocess, tempfile, sys
from PIL import Image, ImageDraw
from scipy import ndimage as nd
sys.path.insert(0,'/home/user/project-vega/tools/art')
from toon_fire import key,size,bleed
R='/home/user/project-vega/'; A=R+'art/effects/unleash/'; U=R+'assets/ui/'
def frames(name):
    with tempfile.TemporaryDirectory() as t:
        subprocess.run(['ffmpeg','-v','error','-y','-i',A+name,f'{t}/%03d.png'],check=True)
        import glob; return [Image.open(f).convert('RGB').copy() for f in sorted(glob.glob(t+'/*.png'))]
def save(o,name): Image.fromarray(bleed(o).astype('uint8')).save(U+name,optimize=True)
def arcs(): save(key(Image.open(A+'lightning_sheet.jpg')),'unleash_arcs.png')
def loop(f,n,step,lo=2):
    s=[np.asarray(i.resize((104,60))).astype(float) for i in f]; best=min(((abs(s[a]-s[a+n*step]).mean(),a) for a in range(lo,len(f)-n*step)),default=(0,0)); print('loop',best); return [f[best[1]+k*step] for k in range(n)]
def plates(im):
    # Steel with bright cyan edges on blue: only the pure blue goes.
    a=np.asarray(im.convert('RGB')).astype(float); r,g,b=a[...,0],a[...,1],a[...,2]; ex=b-np.maximum(r,g); al=1-np.clip((ex-70)/90,0,1); soft=nd.binary_dilation(al<.97); idx=nd.distance_transform_edt(soft,return_distances=False,return_indices=True); c=a.copy(); c[soft]=a[tuple(idx)][soft]*.9
    return np.dstack([c,al*255])
def sheet(f,box,w,h,gold):
    o=np.zeros((h*4,w*4,4))
    for k,i in enumerate(f):
        a=key(i) if gold else plates(i)
        if gold: a[...,3]*=nd.gaussian_filter((a[...,0]>a[...,2]+18).astype(float),.6)
        x0,y0,x1,y1=box; o[k//4*h:k//4*h+h,k%4*w:k%4*w+w]=size(a[y0:y1,x0:x1],w,h)
    return o
def word(who):
    # The letters stand still while everything behind them moves.
    a=np.asarray(Image.open(U+who+'_unleash_glass.png').convert('RGB')).astype(float); c=np.stack([a[k//3*177:k//3*177+177,k%3*530:k%3*530+530].min(2) for k in range(48)])
    low=np.percentile(c,8,axis=0); print(who,np.percentile(low,[50,90,97,99.5]))
    # red: the letters, green: the inside of the glass
    w=np.clip((low-45)/90,0,1); w[:58]=0; w[119:]=0; w[:,:122]=0; w[:,438:]=0
    # green: the inside of the glass, blue: how far inside its golden edge (128 is the edge, 8 a pixel)
    def poly(ps): m=Image.new('L',(530*4,177*4)); ImageDraw.Draw(m).polygon([(x*4,y*4) for x,y in ps],fill=255); return m
    inner=np.asarray(poly(((85,31),(498,31),(506,39),(506,118),(474,150),(33,150),(26,141))).resize((530,177),Image.LANCZOS))
    o=np.asarray(poly(((81,24),(505,24),(513,32),(513,121),(479,154),(30,154),(20,142))))>127; d=(nd.distance_transform_edt(o)-nd.distance_transform_edt(~o))/4; d=np.asarray(Image.fromarray(d.astype('float32')).resize((530,177),Image.BOX))
    Image.fromarray(np.dstack([(w*255).astype('uint8'),inner,np.clip(128+d*8,0,255).astype('uint8')])).save(U+who+'_unleash_word.png',optimize=True)
if __name__=='__main__':
    word('vega'); word('nyx'); arcs()
