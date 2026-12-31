"""Lays the approved shield over the front view, disc on the clamp. lay_front.py <robot.jpg> <out.jpg> [disc x] [disc y] [size]"""
import sys, numpy as np
from PIL import Image, ImageFilter
a=Image.open(sys.argv[1]).convert('RGB'); X,Y,Z=(float(v) for v in (sys.argv[3:6]+['660','490','.9'][len(sys.argv)-3:]))
m=Image.open('art/bosses/dreadnought/hold/shield-master.png'); k=.6076*Z; m2=m.resize((round(m.width*k*2),round(m.height*k*2)),1)
L=Image.new('RGBA',(a.width*2,a.height*2)); L.paste(m2,(round((X-480.2*k)*2),round((Y-516.8*k)*2))); p=np.asarray(L).astype(float); c,al=p[...,:3],p[...,3]/255
glass=np.clip(1-abs(c-np.array([146,192,240])).sum(2)/60,0,1); glass=np.asarray(Image.fromarray((glass*255).astype(np.uint8)).filter(ImageFilter.MedianFilter(7)).filter(ImageFilter.GaussianBlur(1.2))).astype(float)/255
b=np.asarray(a.resize(L.size,1)).astype(float)
warm=np.clip((np.minimum(b[...,0],b[...,1])-b[...,2]-60)/60,0,1)[...,None]   # what glows yellow shines through
tint=(b*np.array([.70,.76,.90])+np.array([6,24,58.]))*(1-warm)+(b*np.array([.97,.95,1.0])+np.array([0,8,20.]))*warm                       # seen through blue glass, still clearly to be read
solid=c*.93+b*.07
o=np.where((al>0)[...,None],glass[...,None]*tint+(1-glass[...,None])*solid,b); o=o*al[...,None]+b*(1-al[...,None])
light=np.clip((c.min(2)-185)/50,0,1)*al*(1-glass); g=np.asarray(Image.fromarray((light*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(11))).astype(float)/255   # the glow
o=255-(255-o)*(1-np.clip(g*1.25,0,1)[...,None]*np.array([.30,.62,.78])); Image.fromarray(o.clip(0,255).astype(np.uint8)).resize(a.size,1).save(sys.argv[2],quality=95)
