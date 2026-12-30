# Everything drawn for Overdrive on Vega: sixteen arcs, the burnt star an arc leaves and the flash it lands with.
import numpy as np, subprocess, tempfile, glob, sys
from PIL import Image, ImageDraw
from scipy import ndimage as nd
sys.path.insert(0,'/home/user/project-vega/tools/art')
from toon_fire import key,size,bleed
R='/home/user/project-vega/'; A=R+'art/effects/'
o=np.zeros((1088,1088,4))
a=key(Image.open(A+'unleash/lightning_sheet.jpg'))
for k in range(16): o[k//4*208:k//4*208+208,k%4*208:k%4*208+208]=size(a[k//4*256:k//4*256+256,k%4*256:k%4*256+256],208,208)
def star(n,r0,r1,seed,cols):
    g=np.random.default_rng(seed); im=Image.new('RGBA',(1024,1024)); d=ImageDraw.Draw(im); w=[(g.uniform(r1*.55,r1) if i%2 else g.uniform(r0*.8,r0*1.2)) for i in range(n*2)]; h=[i*np.pi/n+g.uniform(-.09,.09) for i in range(n*2)]
    for c,m in cols: d.polygon([(512+np.cos(b)*v*m,512+np.sin(b)*v*m) for b,v in zip(h,w)],fill=c)
    return np.asarray(im.resize((256,256),Image.LANCZOS)).astype(float)
o[832:1088,0:256]=star(11,190,490,5,(((58,38,24,170),1),((26,17,14,235),.62)))
o[832:1088,256:512]=star(9,170,500,8,(((74,38,8,255),1),((255,190,60,255),.88),((255,246,206,255),.60)))
Image.fromarray(bleed(o).astype('uint8')).save(R+'tools/bridge3d/surge.png',optimize=True)
