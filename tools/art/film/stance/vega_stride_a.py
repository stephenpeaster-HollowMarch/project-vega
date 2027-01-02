# Vega's run with the cannon straight up the road (208, his pick A of January 2). 16 moments to the right, 16 to the left, each from a grey doll acted out in 3D
# (tools/art/hold/pose.gd, JOB=stride). Looks come from her finished standing drawing, never from the last running one: no chain.
#   vega_stride_a.py guides   the 32 grey dolls on a blue-grey ground, all in ONE scale, and where each stands   -> run3/guide/a-right-00.jpg ... a.json
#   vega_stride_a.py orders   the 32 order forms
import json,sys,numpy as np
from PIL import Image
R='/home/user/project-vega/'; U='https://raw.githubusercontent.com/stephenpeaster-HollowMarch/project-vega/claude/wave3-01/'; V='art/characters/vega/'; D='/tmp/claude-0/s/083671405296/scratchpad/stride3/F/'; BG=(104,110,122)
T=json.load(open(R+V+'run3/guide/a.json')) if 'orders' in sys.argv else None
# {n} the leg nearer to us, {f} the one behind it, {B} the side she comes from, {F} the side she runs to
LEGS=['{f}, stands nearly straight under her, the boot has just come down flat on the ground. {n}, trails: the knee points down, the lower leg goes back to the {B}, the boot is in the air behind her, its sole shows',
'{f}, stands nearly straight under her with the boot flat on the ground. {n}, trails: the knee points down, the lower leg goes back to the {B}, the boot is lifted behind her',
'{f}, stands straight under her, the boot flat on the ground. {n}, swings forward: its knee is beside the other knee, the lower leg lies nearly level, the boot is in the air behind her at the {B}',
'{f}, stands under her, the boot flat on the ground. {n}, swings through: its knee is already in front of the other leg, the lower leg lies nearly level and covers the other shin, the boot is in the air at the {B}',
'{f}, pushes off: it slants down to the {B}, the boot on the ground. {n}, swings forward: the knee is lifted in front of her at the {F}, the lower leg hangs back from it, the boot is in the air',
'{f}, is stretched back to the {B} and pushes off with the front of the boot. {n}, is lifted in front of her: the thigh points to the {F} and down, the lower leg goes back down to the {B}, the boot is in the air',
'{f}, is stretched far back to the {B}, only the toe of the boot touches the ground. {n}, reaches forward to the {F}, the knee bent, the boot is in the air',
'{f}, is stretched far back to the {B}, the boot leaves the ground, its sole begins to show. {n}, reaches forward to the {F}, the lower leg nearly upright, the boot just above the ground',
'{f}, is stretched back to the {B} in the air, the sole of the boot shows. {n}, is in front at the {F} and is about to land on the heel, toe a little raised',
'{f}, is back at the {B} in the air, the sole of the boot shows. {n}, is in front at the {F}, its boot has just landed flat on the ground',
'{f}, is behind her at the {B}, the boot lifted, its sole shows. {n}, carries her, knee bent, the boot flat on the ground',
'{f}, swings forward: its knee is close to the other knee, the boot is lifted behind her at the {B}. {n}, carries her, knee bent, the lower leg slants down to the {B}, the boot flat on the ground',
'{f}, swings through behind the other leg, its boot is in the air behind the shin of the other leg and partly covered by it. {n}, carries her, knee bent, the lower leg slants down to the {B}, the boot on the ground',
'{f}, swings forward behind the other leg, its lower leg and boot are mostly covered by the other boot. {n}, slants down to the {B} and pushes off, the boot on the ground',
'{f}, reaches forward under her, the lower leg nearly upright, the boot just above the ground. {n}, is stretched back to the {B}, the heel lifts, the front of the boot is on the ground',
'{f}, is in front, the boot just above the ground. {n}, is stretched back to the {B}, the boot has left the ground, its sole begins to show']
SIDE={'right':{'n':'her right leg, the one nearer to us','f':'her left leg, the one behind it','B':'left','F':'right'},'left':{'n':'her left leg, the one nearer to us','f':'her right leg, the one behind it','B':'right','F':'left'}}
def legs(w,k): s=LEGS[k if w=='right' else (k+8)%16].format(**SIDE[w]); return s[0].upper()+s[1:].replace('. her','. Her')
def guides():
    t=json.load(open(D+'told.json')); cut={}
    for w in SIDE:
        for k in range(16):
            a=np.asarray(Image.open(D+'%s_%02d.png'%(w,k)).convert('RGB')).astype(float); g=a[...,1]-np.maximum(a[...,0],a[...,2]); al=1-np.clip(g/np.median(g[:30,:30]),0,1); al=np.where(al<.08,0,al); ref=np.median(a[:30,:30].reshape(-1,3),0)
            c=(a-(1-al)[...,None]*ref)/np.maximum(al,.05)[...,None]; y=(c*[.3,.59,.11]).sum(2).clip(0,255); cut[w,k]=(Image.fromarray(np.dstack([y,y,y,al*255]).astype('uint8'),'RGBA'),t[w][k]['floor'])
    box=[(i.getbbox(),f) for i,f in cut.values()]; l=min(b[0]-f[0] for b,f in box); r=max(b[2]-f[0] for b,f in box); up=min(b[1]-f[1] for b,f in box); dn=max(b[3]-f[1] for b,f in box); s=min(960/(r-l),960/(dn-up)); ax=512-(l+r)/2*s; ay=992-dn*s; out={'scale':s,'floor':[ax,ay],'box':{},'shift':{w:(sum(m['tip'][0]-m['floor'][0] for m in t[w])/16-40)*s for w in SIDE}} # shift: so far to the right of her spot lies the cannon further than in the standing drawing; the sheet for the game takes it back, or the cannon hops at every start and stop (a stranger, January 2)
    for (w,k),(i,f) in cut.items():
        i=i.resize((round(i.size[0]*s),)*2,Image.LANCZOS); o=Image.new('RGB',(1024,1024),BG); lay=Image.new('RGBA',(1024,1024)); lay.paste(i,(round(ax-f[0]*s),round(ay-f[1]*s))); o.paste(lay,(0,0),lay); o.save(R+V+'run3/guide/a-%s-%02d.jpg'%(w,k),quality=94); out['box']['%s-%02d'%(w,k)]=lay.getbbox()
    json.dump(out,open(R+V+'run3/guide/a.json','w')); print('scale',round(s,3),'floor',ax,ay)
if sys.argv[1:]==['guides']: guides()

def ticket(w,k):
    t=json.load(open(R+'art/checks/tickets/vega-stand-downrange-3.json')); t.pop('done',None); t['tries']=0; t['scene']='the battle in the game: Vega runs'; t['set_name']='vega-run-a'; t['set']=[]
    t['his_yes']='January 2, about 12:55 AM, pop-up with the doll on the bridge: "A, straight at them (Recommended)"'; t['method']='grey doll of this moment first, her finished standing drawing second'
    g=V+'run3/guide/a-%s-%02d.jpg'%(w,k); x0,y0,x1,y1=[v/1024 for v in T['box']['%s-%02d'%(w,k)]]; h=y1-y0
    t['refs']=[{'file':U+g,'take':'only where everything is: head, body, arms, hand, cannon, legs, boots, braid, the size and the place in the picture','ignore':'that it is grey, its loose jacket, its face, its blue-grey background'},
     {'file':U+V+'run3/stand-final.jpg','take':'how she looks: every part of her clothes, hair, skin, glove, cannon, the line, the colours, the light','ignore':'that she stands still, the position of her legs and the background'}]+t['refs'][1:]
    full=[round(v,3) for v in (x0,y0,x1,y1)]; up=[full[0],full[1],full[2],round(y0+h*.42,3)]; low=[full[0],round(y0+h*.5,3),full[2],full[3]]
    t['look']=[{'what':a,'picture':b,'view':g,'there':b} for a,b in (('cannon, right hand and shoulder',up),('legs and boots',low))]
    t['prompt']=("Draw the woman of the SECOND picture in the pose of the FIRST picture. She runs to the %s across a road, seen from behind, and her cannon points straight away from us the whole time. "%w+
    "THE FIRST PICTURE is a grey doll and only the guide for the pose: head, body, right arm, right hand, the cannon, both legs and both boots are exactly where the doll has them, at the same size and the same place in the picture. Take nothing of its grey colours and nothing of its loose jacket. "
    "HER LEGS: "+legs(w,k)+". Both knees bend forward like human knees. Exactly two legs and two boots. Her body is upright and light on her feet, the hips are under her shoulders and not pushed back. "
    "THE HOLD is the same as in the SECOND picture: the cannon points STRAIGHT AWAY FROM US into the distance and a little up, its stock stands on top of her right shoulder close to her head. Her right arm goes out to the right, the elbow is low, the forearm goes up, the right hand in its black fingerless glove is closed round the pistol grip just right of the stock. Her left arm goes forward to the front of the cannon, in front of her, and is hidden behind body, head and cannon: we see no left hand. We do not see the open end of the barrel, it is on the far side. "
    "HER LOOKS are exactly those of the SECOND picture, part by part: silver white tousled hair, the thick braid with its two gold bands that swings behind her, gold hoop earrings, the black collar, the cropped jacket of thin deep orange mesh with two black chevrons on the sleeve, black ribbed cuff and hem, the dark top showing through at the back, black shorts, black belt with gold loops, a black pouch on each hip, bare brown legs, black boots to below the knee with a gold buckle, the black cannon with gold trim and glowing orange vents at its left and right edge. Warm brown skin, the same everywhere. "
    "Crisp dark ink outlines all the way round her and flat steps of cel shading, light from above, exactly the same hand as the SECOND picture. The background is fully transparent. No shadow, no ground, no writing, nothing grey.")
    return t
if sys.argv[1:]==['orders']:
    for w in SIDE:
        for k in range(16): json.dump(ticket(w,k),open(R+'art/checks/tickets/vega-run-a-%s-%02d.json'%(w,k),'w'),indent=1)
    print('32 orders written'); print(legs('right',7)); print(legs('left',0))
