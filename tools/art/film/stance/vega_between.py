# GUIDES, never art: two moments between two finished drawings of Vega's getting up. Each is then drawn new with her whole sheet.
import numpy as np
from scipy import ndimage as nd
from PIL import Image
G='/home/user/project-vega/art/characters/vega/getup/'
load=lambda n: np.asarray(Image.open(G+n+'.jpg').convert('RGB').resize((1024,1024))).astype(int)
on=lambda p: ~((p[...,1]>p[...,0]+45)&(p[...,1]>p[...,2]+45)); Y,X=np.mgrid[:1024,:1024]
# 0907: between the crouch (0905) and standing (091): her body of 91 set lower over her own calves
a=load('091'); A=on(a); DOWN=48; out=np.zeros_like(a); out[:]=(0,190,40); body=A&(Y<800); legs=A&(Y>=770)
ys,xs=np.nonzero(legs); out[ys,xs]=a[ys,xs]; up=body&~((Y>740)&(X<620)); ys,xs=np.nonzero(up); out[ys+DOWN,xs]=a[ys,xs]
Image.fromarray(out.astype('uint8')).save(G+'guide-0907.jpg',quality=94)
# 0485: her left boot half way between its place in 48 and its place in 49
a,b=load('049'),load('048'); A,B=on(a),on(b); out=np.zeros_like(a); out[:]=(0,190,40); leg=A&(X<446)&(Y>655)&~((Y<700)&(X>425)); ys,xs=np.nonzero(A&~leg)
swing=B&(X<(560-0))&(Y>640)&(X<300+(900-Y)*.62+70)&(X<440); sy,sx=np.nonzero(swing); move=np.interp(sy,[690,900],[16,54]).round().astype(int); out[sy,sx+move]=b[sy,sx]; out[ys,xs]=a[ys,xs]
Image.fromarray(out.astype('uint8')).save(G+'guide-0485.jpg',quality=94)
# The orders
import json
R='/home/user/project-vega/'; B='https://raw.githubusercontent.com/stephenpeaster-HollowMarch/project-vega/claude/wave3-01/art/characters/vega/'
ROUGH="It is a rough guide, put together from pieces, with hard cut edges: leave none of these edges, "
POSES={'0485':("at her left hip, at her left knee and round the left boot","she kneels on her right knee, the sole of the right boot toward us, her left leg is on its way under her: the left knee is bent, a little bare thigh shows between the shorts and the top of the tall left boot, the left boot touches the ground with its toe to the lower left, heel up; her left hand lies on the left knee; her back is bent forward, her right hand reaches for the grip of the cannon, which lies on the ground to the right, muzzle to the right; her braid hangs over her right shoulder"),
'0907':("at both knees and round the cannon","she rises out of bent knees, legs apart, both knees still bent a little, both boots flat, her right elbow points up to the right at the height of her shoulder, her right hand holds the cannon upright close to her right side, its open stock at the top beside her head, its round glowing mouth pointing down at the height of her thigh; her left arm hangs away from her body; her braid falls down over her back")}
for n,(where,pose) in POSES.items():
    t=json.load(open(R+'art/checks/tickets/vega-gu-077.json')); p=t['prompt']; i=p.index("It is a soft frame of a film: "); j=p.index("The pose: "); k=p.index("One head, two arms"); p=p[:i]+ROUGH.replace("hard cut edges","hard cut edges "+where)+p[i+len("It is a soft frame of a film: "):j]+"The pose: "+pose+". "+p[k:]
    t['prompt']=p; t['tries']=0; t['method']='rough guide set together from two finished drawings, drawn new with the sheet, model replicate:google/nano-banana-3'; t['refs'][0]={'file':B+f'getup/guide-{n}.jpg','take':'pose, place and size','ignore':'its cut edges'}; json.dump(t,open(R+f'art/checks/tickets/vega-gu-{n}.json','w'),indent=1,ensure_ascii=False)
# 0937: her cannon swings forward: frame 93 of the movement film, drawn new (a guide set together from 0935 came back at full length)
t=json.load(open(R+'art/checks/tickets/vega-gu-077.json')); p=t['prompt']; j=p.index("The pose: "); k=p.index("One head, two arms")
t['prompt']=p[:j]+"The pose: she stands on both flat boots, legs apart. Her right elbow is raised to the right at the height of her shoulder, the forearm goes behind the cannon. The cannon is held upright at her right side and is swinging forward, away from us, so we see it from behind and it looks SHORT: its flat stock end with the thin gold rim points up and toward us and is exactly as high as the top of her head, its dark rounded lower end is at the height of her belt. It is not longer than that, nothing of it is above her head, there is wide empty green above it; its glowing mouth cannot be seen. Her left hand is on its way to her left hip. Her braid swings to the lower right over her back. "+p[k:]
t['tries']=0; t['method']='frame of the movement film drawn again with the sheet, model replicate:google/nano-banana-3'; t['refs'][0]={'file':B+'getup/guide-0938.jpg','take':'pose, place and size','ignore':'its soft lines'}; json.dump(t,open(R+'art/checks/tickets/vega-gu-0937.json','w'),indent=1,ensure_ascii=False); print(t['prompt'])
