"""A white bar with number and title above a finished picture. The art itself is not touched. label.py <in> <out> <text>"""
import sys
from PIL import Image, ImageDraw, ImageFont
i,o,t=sys.argv[1:4]; a=Image.open(i).convert('RGB'); h=round(a.width*.105); s=h*.5; d=ImageDraw.Draw(a)
while d.textlength(t,font=ImageFont.load_default(s))>a.width*.94: s-=1
b=Image.new('RGB',(a.width,a.height+h),'white'); b.paste(a,(0,h)); ImageDraw.Draw(b).text((a.width/2,h/2),t,fill='black',font=ImageFont.load_default(s),anchor='mm'); b.save(o,quality=95)
