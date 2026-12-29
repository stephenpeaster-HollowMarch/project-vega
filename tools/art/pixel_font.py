# Turns the arcade alphabet (assets/arcade/letters.png) into a font for the
# places that need one: the notes box in the page and the game's own controls.
# Needs fonttools. Writes assets/arcade/pixel.ttf and tools/bridge3d/pixel.woff.
import numpy as np
from PIL import Image
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont
ORDER=" ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789?!.-^v:+><"
m=np.asarray(Image.open('assets/arcade/letters.png').convert('RGBA'))[...,3]>128
U=16; CELL=4; ADV=int(64*.8*U)
def grid(k): c=m[k//16*64:k//16*64+64,k%16*64:k%16*64+64]; return c[4::4,4::4] # cells start at 2, sample their middle
def draw(g):
    pen=TTGlyphPen(None)
    for r,row in enumerate(g):
        c=0
        while c<len(row):
            if not row[c]: c+=1; continue
            e=c
            while e<len(row) and row[e]: e+=1
            x0=(2+c*CELL-6.4)*U; x1=(2+e*CELL-6.4)*U; y1=(62-(2+r*CELL))*U; y0=y1-CELL*U
            pen.moveTo((round(x0),y0)); pen.lineTo((round(x0),y1)); pen.lineTo((round(x1),y1)); pen.lineTo((round(x1),y0)); pen.closePath(); c=e
    return pen.glyph()
def boxes(*L):
    g=np.zeros((15,15),bool)
    for x0,y0,x1,y1 in L: g[y0:y1,x0:x1]=True
    return g
extra={',':boxes((6,12,9,15),(5,14,7,15)),"'":boxes((6,0,9,4)),'"':boxes((3,0,6,4),(8,0,11,4)),'/':boxes(*[(10-i,i*1,13-i,i+2) for i in range(0,11)],(2,12,4,15)),
 '(':boxes((8,0,11,3),(5,3,8,12),(8,12,11,15)),')':boxes((3,0,6,3),(6,3,9,12),(3,12,6,15)),'%':boxes((2,1,5,5),(9,10,12,14),*[(10-i,1+i,12-i,3+i) for i in range(0,10)]),'#':boxes((4,2,6,13),(8,2,10,13),(2,4,12,6),(2,9,12,11)),'=':boxes((3,5,12,7),(3,9,12,11)),'·':boxes((6,6,9,9))}
glyphs={'.notdef':draw(boxes((2,0,12,2),(2,13,12,15),(2,0,4,15),(10,0,12,15))),'space':TTGlyphPen(None).glyph()}; cmap={32:'space'}
for k,ch in enumerate(ORDER):
    if ch in ' v^': continue
    n='u%04X'%ord(ch); glyphs[n]=draw(grid(k)); cmap[ord(ch)]=n
    if ch.isalpha(): cmap[ord(ch.lower())]=n
glyphs['up']=draw(grid(ORDER.index('^'))); cmap[0x25B2]='up'; glyphs['down']=draw(grid(ORDER.index('v'))); cmap[0x25BC]='down'; cmap[0x25B6]='u%04X'%ord('>'); cmap[0x2026]='dots'; glyphs['dots']=draw(boxes((1,12,4,15),(6,12,9,15),(11,12,14,15)))
for ch,g in extra.items(): n='u%04X'%ord(ch); glyphs[n]=draw(g); cmap[ord(ch)]=n
cmap[0x2019]=cmap[ord("'")]
f=FontBuilder(1024,isTTF=True); f.setupGlyphOrder(list(glyphs)); f.setupCharacterMap(cmap); f.setupGlyf(glyphs); f.setupHorizontalMetrics({n:(ADV,0) for n in glyphs})
f.setupHorizontalHeader(ascent=1040,descent=-128); f.setupNameTable({'familyName':'Belles Pixel','styleName':'Regular'}); f.setupOS2(sTypoAscender=1040,sTypoDescender=-128,usWinAscent=1040,usWinDescent=128); f.setupPost(); f.save('assets/arcade/pixel.ttf')
w=TTFont('assets/arcade/pixel.ttf'); w.flavor='woff'; w.save('tools/bridge3d/pixel.woff'); print(len(glyphs),'glyphs')
