"""Puts approved blue soldiers, seen from behind, on a finished film picture. Far ones first.
film_soldiers.py <picture> <out> x:foot:tall[:m] ...   m = mirrored"""
import sys, numpy as np
from PIL import Image, ImageDraw, ImageFilter
import os
FLAT,LEAN=(float(v) for v in os.environ.get('SUN','.27,1.55').split(','))
def cut(f='art/characters/soldier/back-try2.jpg'):
    a=Image.open(f).convert('RGB'); W,H=a.size; s=a.copy(); K=(255,0,255)
    for p in ((2,2),(W-3,2),(2,H-3),(W-3,H-3),(W//2,H-6),(W//2,int(H*.86))): ImageDraw.floodfill(s,p,K,thresh=26)
    bg=np.median(np.asarray(a)[:30].reshape(-1,3).astype(float),0); out=(np.asarray(s)==np.array(K)).all(2); x=np.asarray(a).astype(float)
    out2=np.asarray(Image.fromarray((out*255).astype(np.uint8)).filter(ImageFilter.MaxFilter(5)))>0; d=np.abs(x-bg).max(2)
    al=np.where(out,0,np.where(out2,np.clip((d-10)/70,0,1),1.)); c=(x-bg*(1-al[...,None]))/np.maximum(al[...,None],.15)
    r=Image.fromarray(np.dstack([c.clip(0,255),al*255]).astype(np.uint8),'RGBA'); return r.crop(Image.fromarray(((al>.3)*255).astype(np.uint8)).getbbox())
if __name__=='__main__':
    I=Image.open(sys.argv[1]).convert('RGB'); W,H=I.size; r=cut()
    for spec in sys.argv[3:]:
        v=spec.split(':'); x,foot,tall=map(float,v[:3]); k=tall/r.height; q=r.resize((round(r.width*k),round(tall)),1)
        if len(v)>3: q=q.transpose(Image.FLIP_LEFT_RIGHT)
        ox,oy=round(x-q.width/2),round(foot-tall); m=q.getchannel('A'); h2=round(tall*FLAT); lean=LEAN; m=m.resize((q.width,h2),1); wide=q.width+round(h2*lean)
        m=m.transform((wide,h2),Image.AFFINE,(1,lean,-lean*h2,0,1,0)); s=Image.new('L',(W,H)); s.paste(m,(ox,round(foot-tall*.018)-h2)); d=ImageDraw.Draw(s)
        for cx in (.10,.86): d.ellipse([ox+(cx-.13)*q.width,foot-tall*.045,ox+(cx+.15)*q.width,foot+tall*.006],fill=255)
        s=s.filter(ImageFilter.GaussianBlur(2)).point(lambda v:255 if v>118 else round(v*2.16)).filter(ImageFilter.GaussianBlur(1)); w=np.asarray(s).astype(float)[...,None]/255*.58
        b=np.asarray(I).astype(float)*(1-w*np.array([.86,.80,.66])); I=Image.fromarray(b.clip(0,255).astype(np.uint8)).convert('RGBA'); L=Image.new('RGBA',(W,H)); L.paste(q,(ox,oy)); I.alpha_composite(L); I=I.convert('RGB')
    I.save(sys.argv[2],quality=95)
