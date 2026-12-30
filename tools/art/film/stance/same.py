import sys,json; sys.path.insert(0,'/tmp/claude-0/s/083671405296/scratchpad/fight')
from guide import *
P='/home/user/project-vega/tools/bridge3d/'
d=json.load(open(P+'vega_film.json'))['play']; sh=Image.open(P+'vega_play.png').convert('RGBA'); c=d['clips']['idle']
def today(i,k=1.86):
    fr=c[i]; im=sh.crop((fr[0],fr[1],fr[0]+fr[2],fr[1]+fr[3])); im=im.resize((round(fr[2]*k),round(fr[3]*k)),Image.LANCZOS)
    o=Image.new('RGB',(1024,1024),G); o.paste(im,(round(512+fr[4]*k),round(985+fr[5]*k)),im); return o
if __name__=='__main__':
    o=Image.new('RGB',(2100,1400))
    for j,i in enumerate((0,3,6,9,12)): o.paste(today(i).crop((250,100,780,1024)).resize((400,697)),(j*420,0))
    b=today(0); hx,hy=head(b); print(hx,hy)
    for j,(an,off) in enumerate((((84,18),(100,112)),((80,20),(104,108)),((76,22),(110,104)),((82,28),(100,96)),((78,30),(106,96)))):
        g=b.copy(); paste(g,'c_%d_%d'%an,(hx+off[0],hy+off[1]),.56); g.save(S+f'fight/s_{j}.png'); o.paste(g.crop((250,100,780,1024)).resize((400,697)),(j*420,700))
    o.save(S+'shots/look3.png')
