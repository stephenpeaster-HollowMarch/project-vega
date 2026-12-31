"""Finishes the painted shield: dark lines in the approved blue, no dark strips in the rim, soft glow, clean cut-out.
python3 tools/art/shield_master.py <painted.jpg> <out folder>"""
import sys, numpy as np
from PIL import Image, ImageDraw, ImageFilter
exec(open('tools/art/shield_template.py').read().split('def mask')[0])   # OUT, GLASS, BANDS in the approved picture
a=Image.open(sys.argv[1]).convert('RGB'); W,H=a.size; f=W/1080; k=1660/706
at=lambda p:[(((x-381)*k+113)*f,((y-254)*k+130)*f) for x,y in p]
def area(polys,grow=0):
    m=Image.new('L',(W,H),0); d=ImageDraw.Draw(m)
    for p in polys: d.polygon(at(p),fill=255)
    return np.asarray(m.filter(ImageFilter.MaxFilter(grow*2+1)) if grow>0 else m.filter(ImageFilter.MinFilter(-grow*2+1)) if grow<0 else m)>0
x=np.asarray(a).astype(float).copy()
# the hard white patch on the top edge becomes a soft light, the tick across the left edge goes
if W==756:
    m=Image.new('L',(W,H),0); ImageDraw.Draw(m).polygon([(349,188),(432,169),(437,190),(353,210)],fill=255); m=np.asarray(m.filter(ImageFilter.GaussianBlur(1.2))).astype(float)[...,None]/255
    pale=np.clip((x[...,:1]-175)/30,0,1)*m; x=x*(1-pale*.72)+np.array([160,228,236.])*pale*.72
    x[440:470,130:172]=np.where((np.mgrid[440:470,130:172][0]<472)[...,None],x[470:500,137:179],0)
r,g,b=x[...,0],x[...,1],x[...,2]
# cut-out: how much green is in each pixel, then the green taken out again
key=np.array([0,186,56.]); spill=np.clip((g-np.maximum(r,b))/130,0,1); inner=area([OUT],-6); alpha=np.where(inner,1,1-spill); hard=np.asarray(Image.fromarray(((alpha>.55)*255).astype(np.uint8)).filter(ImageFilter.MedianFilter(5)).filter(ImageFilter.GaussianBlur(.7))).astype(float)/255
x=(x-key*(1-alpha[...,None]))/np.maximum(alpha[...,None],.25); x=np.clip(x,0,255); x[...,1]=np.where(inner,x[...,1],np.minimum(x[...,1],x[...,2]))
# dark ink: inside the rim it becomes a facet edge in light cyan, elsewhere the approved line blue
dark=np.clip((150-x.mean(2))/70,0,1)[...,None]; m=Image.new('L',(W,H),0); d=ImageDraw.Draw(m); RIGHT=[(540,170),(592,136),(636,180),(655,600),(660,690),(648,722),(647,1097),(614,1167),(465,1221),(440,1190),(480,1000)]
d.polygon([(X*W/756,Y*H/1344) for X,Y in RIGHT],fill=255); rim=~(area([GLASS],9)|(np.asarray(m)>0)); LINE=np.array([28,108,178.]); EDGE=np.array([128,212,236.])
x=np.where(rim[...,None],x*(1-dark)+EDGE*dark,x*(1-dark)+LINE*dark)
strip=(rim&(x[...,0]<118)&(x[...,2]>150))[...,None]; x=np.where(strip,x*.35+EDGE*.65,x)
# soft light round everything white, only on the shield itself
white=np.clip((x.min(2)-190)/50,0,1)*hard; gl=np.asarray(Image.fromarray((white*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(9*f/.7))).astype(float)/255; gl=np.clip(gl*1.1,0,1)[...,None]*.55
x=255-(255-x)*(1-gl*np.array([.35,.75,.95])); x=np.clip(x,0,255)
o=np.dstack([x,hard*255]).astype(np.uint8); out=Image.fromarray(o,'RGBA'); out.save(sys.argv[2]+'/shield-master.png')
bg=Image.new('RGBA',out.size,(0,186,56,255)); bg.alpha_composite(out); bg.convert('RGB').save(sys.argv[2]+'/shield-master-green.jpg',quality=95)
