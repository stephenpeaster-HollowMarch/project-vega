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
# 0937: her cannon swings forward, seen from behind: from 0935, its lower half only half as long, no glowing mouth
def cannon():
    a=load('0935'); A=on(a); out=a.copy(); green=np.median(a[:30].reshape(-1,3),0); x0,x1,y0,y1=604,712,338,566
    part=a[y0:y1,x0:x1].copy(); mask=A[y0:y1,x0:x1]; from_=nd.binary_dilation(mask,iterations=4); out[y0:y1+6,x0:x1+8]=green; out[y0:y1,x0:x1]=np.where(from_[...,None],green,a[y0:y1,x0:x1]); h=int((y1-y0)*.52)
    small=np.asarray(Image.fromarray(part[:190].astype('uint8')).resize((x1-x0,h),Image.LANCZOS)).astype(int); sm=on(small); ys,xs=np.nonzero(sm); out[y0+ys,x0+xs]=small[ys,xs]
    Image.fromarray(out.astype('uint8')).save(G+'guide-0937.jpg',quality=94)
cannon()
t=json.load(open(R+'art/checks/tickets/vega-gu-0907.json')); p=t['prompt']; i=p.index("hard cut edges at both knees and round the cannon"); p=p.replace("hard cut edges at both knees and round the cannon","hard cut edges round the lower half of the cannon"); j=p.index("The pose: "); k=p.index("One head, two arms")
t['prompt']=p[:j]+"The pose: she stands on both flat boots, legs apart, her right fist in the black glove holds the cannon by its grip beside her head; the open stock is at the top; the cannon is swinging FORWARD, so its lower half points away from us and looks short: it gets a little narrower toward its lower end, ends at the height of her belt with a dark rounded rim, and its glowing mouth cannot be seen; the two windows with orange slits stay; her left arm hangs away from her body, the hand near her left hip; her braid falls down over her back. "+p[k:]
t['tries']=0; t['refs'][0]={'file':B+'getup/guide-0937.jpg','take':'pose, place and size','ignore':'its cut edges'}; json.dump(t,open(R+'art/checks/tickets/vega-gu-0937.json','w'),indent=1,ensure_ascii=False); print(t['prompt'])
