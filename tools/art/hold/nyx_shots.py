# nyx_shots.py OUT: every shot of the film with the picture before and after
from PIL import Image,ImageDraw
import sys
ks=[k for s in range(3,168,10) for k in (s-1,s,s+1)]; o=Image.new('RGB',(12*200,5*262)); d=ImageDraw.Draw(o)
for i,k in enumerate(ks): a=Image.open('/dev/shm/shots/nyx_%s/%03d.jpg'%(sys.argv[2],k)); x,y=i%12*200,i//12*262; o.paste(a.crop((110,390,650,1097)).resize((200,262),Image.LANCZOS),(x,y)); d.text((x+4,y+4),str(k),fill=(255,0,0))
o.save(sys.argv[1],quality=93)
