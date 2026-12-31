#!/usr/bin/env python3
"""The same sheets with a title and captions, for people. Never send these to a picture or film model: writing in a reference comes back as writing."""
import glob, os
from PIL import Image, ImageDraw, ImageFont
F='assets/fonts/'; NAME={'raider':'RAIDER','runner':'BOMB RUNNER','mantis':'MANTIS','crawler':'CRAWLER','wasp':'WASP SOLDIER','worker':'SAW WORKER','brute':'FURNACE BRUTE','racer':'DRILL RACER','hive-queen':'HIVE QUEEN','thresher':'THRESHER','soldier':'BLUE SOLDIER','heavy-laser':'HEAVY LASER','back-mortar':'BACK MORTAR','vega':'VEGA','nyx':'NYX','dreadnought-phase1':'DREADNOUGHT  PHASE 1','dreadnought-shield':'DREADNOUGHT  PHASE 2, SHIELD','dreadnought-bare':'DREADNOUGHT  PHASE 2, SHIELD BROKEN','items-pickups':'PICKUPS AND TRAPS','items-gear':'WEAPONS, POWERS, CHEST'}
WAVE={**dict.fromkeys(('raider','runner','dreadnought-phase1','dreadnought-shield','dreadnought-bare'),'(200,40,40)'),**dict.fromkeys(('mantis','crawler','wasp','hive-queen'),'(110,60,170)'),**dict.fromkeys(('worker','brute','racer','thresher'),'(190,130,30)')}
def font(s):
    f=[x for x in glob.glob('assets/**/*.ttf',recursive=True)+glob.glob('assets/**/*.otf',recursive=True)]; f.sort(key=lambda x:('Bold' not in x,x)); return ImageFont.truetype(f[0],s) if f else ImageFont.load_default(s)
os.makedirs('art/sheets/labelled',exist_ok=True)
for n,title in NAME.items():
    a=Image.open('art/sheets/%s.jpg'%n).convert('RGB'); W,H=a.size; o=Image.new('RGB',(W,H+150),(24,30,44)); o.paste(a,(0,150)); d=ImageDraw.Draw(o); c=eval(WAVE.get(n,'(40,90,200)')); d.rectangle((0,0,26,150),fill=c); d.rectangle((0,144,W,150),fill=c)
    d.text((64,75),title,font=font(84),fill='white',anchor='lm'); r='BULLET BELLES  REFERENCE SHEET' if d.textlength(title,font=font(84))<W-1050 else 'REFERENCE SHEET'; d.text((W-50,75),r,font=font(40 if len(r)>20 else 30),fill=(150,165,190),anchor='rm'); o.save('art/sheets/labelled/%s.jpg'%n,quality=92)
