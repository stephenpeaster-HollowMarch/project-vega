#!/usr/bin/env python3
"""Reference sheets of the Dreadnought: every view at one scale on one floor line,
close-ups of what goes wrong most often, his colours measured from the drawing.
  python3 -I tools/art/duel/sheet.py 1|2 out.jpg"""
import sys, numpy as np
from PIL import Image, ImageDraw, ImageFont
D='art/bosses/dreadnought/'; V=D+'views/'; BG=(222,226,231); INK=(34,30,38)
F=lambda s,b=True: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf'%('-Bold' if b else ''),s)
ONE=int(sys.argv[1])==1
VIEWS=[(D+'phase1.jpg','FRONT'),(V+'p1-quarter.jpg','THREE-QUARTER'),(V+'p1-side.jpg','SIDE'),(V+'p1-back.jpg','BACK')] if ONE else \
      [(D+'phase2.jpg','FRONT, SHIELD OFF'),(V+'p2-shield-front.jpg','FRONT, SHIELD UP'),(V+'p2-quarter.jpg','SWORD SIDE'),(V+'p2-shield-quarter.jpg','SHIELD SIDE'),(V+'p2-side.jpg','SIDE'),(V+'p2-back.jpg','BACK')]
# name, picture, box in 1024ths
CLOSE=[('HEAD: 2 WHOLE HORNS, 2 FINS, GREEN GEM',D+'phase1.jpg',(340,70,684,414)),('CHEST: 3 YELLOW CHEVRONS',D+'phase1.jpg',(370,280,654,564)),('CANNON: 8 HOLES, 4 LIT',D+'phase1.jpg',(20,300,310,590)),('FOOT: 3 GREY TOES',D+'phase1.jpg',(170,760,420,1010)),('KNEE: GOLD V, GREY DISC',D+'phase1.jpg',(220,540,470,790))] if ONE else \
      [('HEAD: 2 WHOLE HORNS, 2 FINS, GREEN GEM',D+'phase2.jpg',(340,70,684,414)),('SWORD GROWS OUT OF THE STUMP: NO HAND, NO HANDLE',D+'phase2.jpg',(70,330,350,610)),('BLADE: WHITE CORE, RED EDGE, ONE POINT',D+'phase2.jpg',(10,480,350,820)),('LEFT CANNON: BURNT OUT, NO LIGHTS',D+'phase2.jpg',(700,290,1010,600)),('SHIELD: SITS ON THE LEFT FOREARM',V+'p2-shield-front.jpg',(390,330,790,730))]
COLOURS=[('ARMOUR',(200,52,60)),('ARMOUR, SHADE',(140,34,46)),('GOLD',(228,172,62)),('STEEL',(122,122,130)),('JOINTS',(58,56,64)),('LIGHTS',(255,176,40)),('EYES',(255,120,30)),('GEM',(70,170,90))]+([] if ONE else [('BLADE CORE',(255,246,226)),('BLADE EDGE',(255,74,34)),('SHIELD',(60,190,255)),('SHIELD RIM',(170,240,255))])
def body(path):
    im=Image.open(path).convert('RGB').resize((1024,1024),Image.LANCZOS); a=np.asarray(im).astype(int); g=np.median(np.concatenate([a[:12].reshape(-1,3),a[-12:].reshape(-1,3)]),axis=0)
    red=(a[...,0]-a[...,1]>60)&(a[...,0]>90)|(a.sum(2)<230); ys=np.where(red.sum(1)>6)[0]; floor=ys.max(); return im,g,floor
cols=len(VIEWS) if ONE else 3; rows=1 if ONE else 2; CW=760; CH=760; W=CW*cols+80; HB=430; H=130+rows*(CH+44)+HB+30
out=Image.new('RGB',(W,H),BG); d=ImageDraw.Draw(out)
d.text((40,34),'DREADNOUGHT',font=F(52),fill=INK); d.text((40+d.textlength('DREADNOUGHT',font=F(52))+34,48),'PHASE 1, UNDAMAGED, NO SHIELD' if ONE else 'PHASE 2, PLASMA SWORD AND ENERGY SHIELD',font=F(34),fill=(176,44,52))
for i,(p,name) in enumerate(VIEWS):
    im,g,floor=body(p); x=40+(i%cols)*CW; y=130+(i//cols)*(CH+44); s=CW/1024
    im=Image.fromarray((np.asarray(im).astype(float)+(np.array(BG)-g)).clip(0,255).astype('uint8')).resize((CW,CW),Image.LANCZOS)
    dy=int(CH-40-floor*s); cell=Image.new('RGB',(CW,CH),BG); cell.paste(im,(0,dy)); out.paste(cell,(x,y))
    d.line((x+30,y+CH-38,x+CW-30,y+CH-38),fill=(170,174,182),width=2); d.text((x+CW/2,y+CH+2),name,font=F(24),fill=INK,anchor='mm')
y=130+rows*(CH+44)+16; n=len(CLOSE); w=min(330,int((W-80)*(.72 if ONE else .70)/n)-18)
for i,(name,p,b) in enumerate(CLOSE):
    x=40+i*(w+18); im=Image.open(p).convert('RGB').resize((1024,1024),Image.LANCZOS).crop(b).resize((w,w),Image.LANCZOS); out.paste(im,(x,y)); d.rectangle((x,y,x+w,y+w),outline=INK,width=3)
    words=name.split(); line=''; ly=y+w+10
    for q in words:
        if d.textlength(line+q,font=F(17))>w: d.text((x,ly),line,font=F(17),fill=INK); ly+=21; line=''
        line+=q+' '
    d.text((x,ly),line,font=F(17),fill=INK)
x0=40+n*(w+18)+16; k=2 if ONE else 3; cw=(W-40-x0)/k; ch=92
for i,(name,c) in enumerate(COLOURS):
    x=x0+(i%k)*cw; yy=y+(i//k)*ch; d.rectangle((x,yy,x+62,yy+62),fill=c,outline=INK,width=3); d.text((x+72,yy+8),name,font=F(15),fill=INK); d.text((x+72,yy+32),'#%02X%02X%02X'%c,font=F(15,False),fill=INK)
out.save(sys.argv[2],quality=93); print(out.size)
