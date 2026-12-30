# Everything drawn for Overdrive on Vega: the aura (twelve pictures that loop),
# sixteen arcs, the burnt star an arc leaves and the flash it lands with.
import numpy as np, subprocess, tempfile, glob, sys
from PIL import Image, ImageDraw
from scipy import ndimage as nd
sys.path.insert(0,'/home/user/project-vega/tools/art')
from toon_fire import key,size,bleed
R='/home/user/project-vega/'; A=R+'art/effects/'
o=np.zeros((2048,2048,4))
with tempfile.TemporaryDirectory() as t:
    subprocess.run(['ffmpeg','-v','error','-y','-i',A+'surge/aura.mp4',f'{t}/%03d.png'],check=True); f=[Image.open(x).convert('RGB').copy() for x in sorted(glob.glob(t+'/*.png'))]
s=[np.asarray(i.resize((90,90))).astype(float) for i in f]; print(len(f),f[0].size)
best=min((abs(s[a]-s[a+48]).mean(),a) for a in range(2,len(f)-48)); print('loop',best)
for k in range(12):
    a=key(f[best[1]+k*4]); a[...,3]*=nd.gaussian_filter((a[...,0]>a[...,2]+14).astype(float),.5); l=a[...,:3].max(2); thin=(a[...,0]<l+1)&(a[...,1]>a[...,0]); a[thin,0]=a[thin,1]*1.05; a[...,:3]=np.clip(a[...,:3],0,255); q=size(a,400,400); m=np.arange(400); q[...,3]*=np.clip(np.minimum(m,399-m)/6,0,1)[None,:]; o[k//4*400:k//4*400+400,k%4*400:k%4*400+400]=q
a=key(Image.open(A+'unleash/lightning_sheet.jpg'))
for k in range(16): o[1208+k//4*208:1208+k//4*208+208,k%4*208:k%4*208+208]=size(a[k//4*256:k//4*256+256,k%4*256:k%4*256+256],208,208)
def star(n,r0,r1,seed,cols):
    g=np.random.default_rng(seed); im=Image.new('RGBA',(1024,1024)); d=ImageDraw.Draw(im); w=[(g.uniform(r1*.55,r1) if i%2 else g.uniform(r0*.8,r0*1.2)) for i in range(n*2)]; h=[i*np.pi/n+g.uniform(-.09,.09) for i in range(n*2)]
    for c,m in cols: d.polygon([(512+np.cos(b)*v*m,512+np.sin(b)*v*m) for b,v in zip(h,w)],fill=c)
    return np.asarray(im.resize((256,256),Image.LANCZOS)).astype(float)
o[1208:1464,840:1096]=star(11,190,490,5,(((58,38,24,170),1),((26,17,14,235),.62)))
o[1208:1464,1104:1360]=star(9,170,500,8,(((74,38,8,255),1),((255,190,60,255),.88),((255,246,206,255),.60)))
Image.fromarray(bleed(o).astype('uint8')).save(R+'tools/bridge3d/surge.png',optimize=True)
