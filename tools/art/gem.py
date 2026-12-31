"""The gem on the Dreadnought's forehead bright green, in two shades. gem.py <front view 1024> <out>"""
import sys, numpy as np
from PIL import Image, ImageDraw, ImageFilter
a=Image.open(sys.argv[1]).convert('RGB'); x=np.asarray(a).astype(float); m=Image.new('L',(4096,4096),0); d=ImageDraw.Draw(m)
d.polygon([(int(X*4),int(Y*4)) for X,Y in ((512,217.5),(516.8,223),(517.2,232),(511.8,239.5),(506.6,232),(507,223))],fill=255); half=Image.new('L',(4096,4096),0); ImageDraw.Draw(half).polygon([(int(X*4),int(Y*4)) for X,Y in ((511,217),(520,217),(520,240),(511.8,240),(513.5,230))],fill=255)
f=lambda i:np.asarray(i.resize((1024,1024),1).filter(ImageFilter.GaussianBlur(.35))).astype(float)[...,None]/255
m,h=f(m),f(half); g=np.array([40,190,84.])*(1-h)+np.array([132,255,158.])*h; Image.fromarray((x*(1-m)+g*m).clip(0,255).astype(np.uint8)).save(sys.argv[2],quality=96)
