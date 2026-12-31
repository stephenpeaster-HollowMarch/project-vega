import sys; S='/tmp/claude-0/s/083671405296/scratchpad/k/'; sys.path.insert(0,S)
from plain import *
from concurrent.futures import ProcessPoolExecutor as P
NAMES=[('front','FRONT'),('quarter shield','TURNED, SHIELD SIDE NEAR'),('shield side','FROM HIS SHIELD SIDE'),('back','BACK'),('sword side','FROM HIS SWORD SIDE'),('quarter sword','TURNED, SWORD SIDE NEAR')]
def one(v): im,m=shot(ONE,v,1024,span=1.24); im.save(S+'one-'+v.replace(' ','-')+'.png'); return v
if __name__=='__main__':
    with P(3) as p: list(p.map(one,VIEWS))
    o=Image.new('RGB',(3*760+40,2*840+70),'white'); d=ImageDraw.Draw(o)
    for i,(v,n) in enumerate(NAMES): o.paste(Image.open(S+'one-'+v.replace(' ','-')+'.png').resize((760,760),1),(i%3*780,i//3*840+60)); d.text((i%3*780+10,i//3*840+8),n,fill='black',font_size=40)
    for x,(n,col) in zip((10,470,930,1500),(('forearm',(225,45,50)),('cannon',(70,74,84)),('clamp, holds the shield',(20,20,24)),('sword',(255,140,60)))): d.rectangle((x,1696,x+40,1736),fill=col); d.text((x+54,1696),n,fill='black',font_size=34)
    o.save(S+'every-side.jpg',quality=93)
