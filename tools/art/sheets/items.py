#!/usr/bin/env python3
"""The reference sheets of the items, put together from the paintings the game itself uses: every item once around itself."""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage
G='tools/bridge3d/'; BG=(233,236,239); W,H=2720,1530
def rows(a):   # the painted pictures of a sheet, row by row, left to right
    al=np.asarray(a)[...,3]>24; line=al.any(1); out=[]; y=0
    while y<len(line):
        if not line[y]: y+=1; continue
        e=y
        while e<len(line) and line[e]: e+=1
        c=al[y:e].any(0); x=0; R=[]
        while x<len(c):
            if not c[x]: x+=1; continue
            f=x
            while f<len(c) and c[f]: f+=1
            if f-x>12 and e-y>12: R.append(a.crop((x,y,f,e)))
            x=f
        out.append(R); y=e
    return [r for r in out if r]
def put(o,a,cx,foot,high):
    k=high/a.height; a=a.resize((max(1,round(a.width*k)),round(high)),Image.LANCZOS); o.paste(a,(round(cx-a.width/2),round(foot-high)),a)
def flat(f): # a picture on a plain ground, cut free: what lies outside goes, the ink line stays whole, its soft edge is freed from the ground
    a=Image.open(f).convert('RGB'); x=np.asarray(a).astype(float); g=np.median(np.concatenate([x[:6].reshape(-1,3),x[-6:].reshape(-1,3)]),0); green=g[1]>g[0]+60
    d=np.abs(x-g).max(2); lb,n=ndimage.label(d<14); edge=set(np.unique(np.concatenate([lb[0],lb[-1],lb[:,0],lb[:,-1]])))-{0}; out=np.isin(lb,list(edge))
    if n>1: # openings in grips and stocks: large, perfectly even patches of the ground inside the drawing
        size=ndimage.sum(np.ones_like(d),lb,range(1,n+1)); even=ndimage.mean(d,lb,range(1,n+1))
        for k in range(n):
            if k+1 not in edge and size[k]>HOLE*d.size and even[k]<5: out|=lb==k+1
    near=ndimage.binary_dilation(out,iterations=7); free=(x[...,1]-np.maximum(x[...,0],x[...,2]))/(g[1]-max(g[0],g[2])) if green else 1-np.clip((d-8)/70,0,1)
    al=np.where(out,0,np.where(near,1-np.clip(free,0,1),1)); al=np.where(near,np.clip((al-.30)/.55,0,1),al); k=np.maximum(al,.35)[...,None] # below a third it is only haze of the ground
    x=np.where(near[...,None],np.clip((x-(1-al[...,None])*g)/k,0,255),x)
    if green: x[...,1]=np.where(near,np.minimum(x[...,1],np.maximum(x[...,0],x[...,2])),x[...,1])
    al=(al*255).astype(np.uint8); r=Image.fromarray(np.dstack([x,al]).astype(np.uint8),'RGBA'); return r.crop(Image.fromarray(np.where(al>90,255,0).astype(np.uint8)).getbbox())
HOLE=.0006
def frame(o,x0,y0,x1,y1): ImageDraw.Draw(o).rounded_rectangle((x0,y0,x1,y1),16,outline=(150,158,168),width=3)
if __name__=='__main__':
    R=rows(Image.open(G+'turns.png').convert('RGBA')); g=rows(Image.open(G+'goods.png').convert('RGBA')); print([(len(r),r[0].size) for r in g])
    turn=[sum(R[a:b],[]) for a,b in ((0,3),(3,6),(6,8),(8,11),(11,13),(13,15))]; gem=[x for r in g for x in r if 150<x.width<240 and 200<x.height<320][:36]
    o=Image.new('RGB',(W,H),BG); order=[turn[4],turn[5],gem,turn[2],turn[3],turn[0],turn[1]]
    for j,S in enumerate(order):
        c,r=j%2,j//2; x0,y0=30+c*1335,26+r*372; frame(o,x0,y0,x0+1310,y0+356); n=len(S); print(j,n)
        k1=min(310/max(s.height for s in S),205/max(s.width for s in S))
        for k in range(6): a=S[round(k*n/6)%n]; put(o,a,x0+120+k*214,y0+335,a.height*k1)
    x0,y0=1365,26+3*372; frame(o,x0,y0,x0+1310,y0+356); rest=[x for r in g for x in r if x not in gem and x.height>100]; print([x.size for x in rest])
    for k,a in enumerate(rest[:4]): put(o,a,x0+190+k*330,y0+335,min(310,290*a.height/a.width))
    o.save('art/sheets/items-pickups.jpg',quality=95)
    o=Image.new('RGB',(W,H),BG); C='art/characters/'
    for r,who in enumerate(('vega','nyx')):
        frame(o,30,26+r*372,1980,26+r*372+356)
        V=[flat(C+who+'/cannon/'+s+'.jpg') for s in ('left','right','front','back')]; side=min(300,620*V[0].height/V[0].width); k1=side/V[2].height # one gun, one size: front and back as high as from the side
        for k,a in enumerate(V): hi=side if k<3 else a.height*k1; print(who,k,a.size,round(hi)); put(o,a,(370,1010,1450,1790)[k],26+r*372+178+side/2,hi)
    frame(o,2005,26,2690,26+728); icons=Image.open(G+'power_icons.png').convert('RGBA'); dark=Image.new('RGB',(655,698),(24,34,54)); 
    for k in range(8): a=icons.crop((k*128,0,k*128+128,128)).resize((168,168),Image.LANCZOS); dark.paste(a,(70+(k%2)*300+20,8+(k//2)*172),a)
    o.paste(dark,(2020,41)); y=26+2*372; frame(o,30,y,2690,H-26)
    for k,s in enumerate(('chest-front','chest-side')): a=flat('art/payout/'+s+'.jpg'); hi=640; put(o,a,(800,1920)[k],y+365+hi/2,hi)
    o.save('art/sheets/items-gear.jpg',quality=95)
