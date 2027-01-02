#!/usr/bin/env python3
"""Cuts Vega's turning drawing free and packs it for the game: vega_turn.png / .json, in the size and on the ground line of her stance."""
import json, sys, os, numpy as np
from PIL import Image
sys.argv=sys.argv[:1]; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from nyx import free, trim
R='/home/user/project-vega/'; A=R+'art/characters/vega/'; P=R+'tools/bridge3d/'; TALL=632.8
st=json.load(open(P+'vega_stance.json')); still=free(A+'stance/neutral-no-braid.jpg') if os.path.exists(A+'stance/neutral-no-braid.jpg') else free(A+'stance/neutral.jpg')
n=still.shape[0]/1024; a=still[...,3]>60; x0=np.nonzero(a.any(0))[0][0]/n; y1=np.nonzero(a.any(1))[0][-1]/n; b=st['body']
cx=x0-(b[4]+2); floor=y1-(b[5]+b[3]-3); print('stance: left edge %.1f, lowest %.1f -> middle %.1f floor %.1f'%(x0,y1,cx,floor))
o,ox,oy=trim(free(A+'run/turn.jpg'),TALL/st['tall'],cx,floor); h,w=o.shape[:2]; H,W=(h+3)//4*4,(w+3)//4*4; sheet=np.zeros((H,W,4),'uint8'); sheet[:h,:w]=o; Image.fromarray(sheet).save(P+'vega_turn.png',optimize=True)
k=TALL/st['tall'] # the barrel points away from us: the shot leaves over the top of the cannon, at 504,70 in the drawing
json.dump({'size':[W,H],'tall':TALL,'turn':[[0,0,w,h,round(float(ox),1),round(float(oy),1)]],'tips':[[round((504-cx)*k,1),round((floor-62)*k,1)]]},open(P+'vega_turn.json','w')); print(W,H,ox,oy)
