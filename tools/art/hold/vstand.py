# beside her own standing drawing as the game shows it (picture 025 of today's film), all at the same size
import sys
from PIL import Image,ImageDraw
S='/tmp/claude-0/s/083671405296/scratchpad/'; o=Image.new('RGB',(4*460,2*460)); d=ImageDraw.Draw(o)
a=Image.open('/dev/shm/shots/doll_today/025.jpg').convert('RGB'); o.paste(a.crop((255,560,555,1010)).resize((306,460),Image.LANCZOS),(70,0)); o.paste(a.crop((325,630,475,780)).resize((456,456),Image.LANCZOS),(0,460)); d.text((5,5),'HER STANDING DRAWING',fill=(255,255,0))
for i,n in enumerate(sys.argv[1:4]):
    a=Image.open(S+'stride3/%s/right_05.png'%n).convert('RGB'); o.paste(a.crop((150,60,870,860)).resize((410,456),Image.LANCZOS),((i+1)*460,0)); b=Image.open(S+'stride3/%s/right_09.png'%n).convert('RGB'); o.paste(b.crop((340,200,610,470)).resize((456,456),Image.LANCZOS),((i+1)*460,460)); d.text(((i+1)*460+5,5),n,fill=(255,255,0))
o.save(S+'shots/ab.jpg',quality=92)
