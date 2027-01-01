# Nyx's run (number 9 of the list: as sharp as Vega): one order for each pose of today's run. nyx_run.py writes the tickets.
import json
R='/home/user/project-vega/'; B='https://raw.githubusercontent.com/stephenpeaster-HollowMarch/project-vega/claude/wave3-01/'
base=json.load(open(R+'art/checks/tickets/nyx-gu-028.json')); head=base['prompt'][:base['prompt'].index(' The pose:')].replace(' Her short skirt always covers her hips.',''); tail=base['prompt'][base['prompt'].index(' One head, two ponytails'):]
# Her skirt stays down (me, January 1): in the soft film it flies up and shows her from below. That is not drawn.
SKIRT=' ONE THING IS DIFFERENT from the first picture: her skirt does not fly up. It is longer than there: its hem lies in the middle of her thighs all the way round, well below her seat, and only the hem swings. Seen through the skirt her black bodysuit has exactly the cut of the SECOND picture. No shorts. Her bare thighs have no strap and no band.'
HAIR=' Her head is where it is in the FIRST picture and turned a little to the right, with ONE cap of hair. Two black clips sit high on it, one on each side, and from each clip one ponytail swings back to the LEFT with the run, the nearer one in front of the farther one. There is no hair hanging on the right side of her head, and nothing of the hair of the SECOND picture is laid over it.'
HAND=' Her left hand holds the grip at the back of the cannon, its forearm passes in front of her waist.'
FREE=' The grip at the back of the cannon is EMPTY: only the bare black grip, no hand, no thumb, no finger and no skin colour on it, exactly as in the FOURTH picture, a close-up of the cannon. The left hand on the grip in the SECOND picture is NOT drawn.'
SAME=' The SECOND picture is the same run, finished, a moment earlier: right arm, cannon, skirt and hair clips are drawn exactly like there (right elbow bent at her side, forearm level, the cannon high at her waist, its back end over her belt), only moved with her body to where they are in the FIRST picture. The rear grip of the cannon is BARE like there: no hand, no finger. Her legs, her left arm and the way her hair flies are those of the FIRST picture, not of the second. The FOURTH picture only shows her clothes from behind, nothing of its hands, arms, hair or pose.'
GUN=' Her right hand in the black glove holds the cannon from above by its carrying handle, the cannon hangs at her right hip, its back end at her waist, the barrel points to the right and a little up.'
# Words did not keep the skirt down (the soft guide shows it flying), so its size is painted into the guide as a flat patch.
HEM={'02':[(405,478),(470,470),(512,468),(540,490),(552,540),(548,590),(500,600),(440,598),(385,585),(362,560),(368,510)],
 '04':[(420,492),(490,490),(520,515),(560,545),(575,590),(540,612),(470,615),(410,600),(352,575),(342,530)],
 '06':[(420,475),(475,472),(500,490),(545,505),(580,545),(588,580),(545,600),(480,612),(420,610),(370,590),(360,545),(385,505)],
 '08':[(415,458),(480,455),(540,475),(575,500),(592,550),(580,590),(520,600),(450,605),(395,600),(362,575),(370,525)],
 '10':[(405,470),(470,460),(535,480),(572,520),(588,560),(575,600),(510,610),(440,608),(385,598),(352,560),(365,510)],
 '12':[(425,500),(470,490),(540,510),(575,545),(590,590),(545,608),(480,612),(420,605),(370,580),(355,540)],
 '14':[(420,490),(490,480),(525,500),(555,545),(565,595),(520,612),(455,612),(405,600),(355,570),(350,540)],
 '16':[(415,465),(500,450),(530,478),(548,530),(552,590),(510,605),(450,605),(395,590),(372,560),(385,510)]}
def patch(k):
    from PIL import Image,ImageDraw
    A=R+'art/characters/nyx/run/guide-right-'; im=Image.open(A+k+'.jpg').convert('RGB'); d=ImageDraw.Draw(im); q=HEM[k]; n=max(range(len(q)),key=lambda i:q[i][0])
    d.polygon(q,fill=(128,104,150)); d.line([v for v in q if v[1]>=q[n][1]-25],fill=(205,160,255),width=5); im.save(A+k+'-skirt.jpg',quality=94)
DOWN=" HER SKIRT: in the FIRST picture a flat purple patch shows its size and place, from the belt down to the middle of her thighs. Draw the finished skirt there, exactly that big, no shorter, in the cloth of the SECOND picture: see-through lilac with soft folds and a glowing hem, her black bodysuit dimly seen through it with the cut of the FOURTH picture. Below the hem only her thighs are seen, nothing of her seat. No shorts, no strap, no band."
POSE={
 '00':'she runs to the right. Both feet are off the road: her left leg is stretched out far behind her to the lower left, we look at the dark sole of its boot, her right leg comes forward to the right, slightly bent, the foot about to land. Her left arm swings out to the left, bent, its glove beside her hip.',
 '02':'she runs to the right. Her right foot stands on the road under her, toe to the right, the knee bent. Her left leg is bent and swings up behind her to the left, we look at the sole of its boot. Her left arm is bent and close to her side.',
 '04':'she runs to the right. Her right leg stands straight under her on the road. Her left leg is bent at the knee, its boot crosses behind the right leg at the height of the knee, pointing to the left. Her left arm is bent, the elbow to the left, its hand in front of her waist and hidden.',
 '06':'she runs to the right. She pushes off with her right foot, which is at the lower left on its toes. Her left knee comes forward to the right, its boot hangs under it. Her left arm swings forward in front of her body, which hides all of it.',
 '08':'she runs to the right. Both feet are off the road: her right leg is stretched out behind her to the lower left, her left leg reaches forward to the right, the foot about to land. Her left arm swings forward in front of her body, which hides all of it.',
 '10':'she runs to the right. Her left foot stands on the road under her, a little to the right, the knee bent. Her right leg is bent and swings up behind her to the left, we look at the sole of its boot. Her left arm swings forward in front of her body, which hides all of it.',
 '12':'she runs to the right. Her left leg stands straight under her on the road. Her right leg is bent at the knee, its boot behind the left knee, pointing to the left. Her left arm swings forward in front of her body, which hides all of it.',
 '14':'she runs to the right. She pushes off with her left foot, which is at the lower left. Her right knee comes forward, its boot hangs in front of the left shin. Her left arm is bent, the elbow to the left, its hand in front of her waist and hidden.',
 '16':'she runs to the right. Her left foot leaves the road at the lower left, her right leg swings forward, the knee bent, its boot pointing down. Her left arm is bent and swings out to the left.',
 'in':'she sets off to the right from standing: both boots on the road, legs apart, her weight goes over to the right leg, the body leans a little to the right. Her left arm is in front of her body.',
 'out':'she comes to a stop after running to the right: both boots on the road, legs apart, the right knee bent a little, the body upright again. Her left arm is in front of her body.'}
for k in HEM: patch(k)
for k,p in POSE.items():
    n='nyx-run-'+k; f=f'art/characters/nyx/run/guide-right-{k}'+('-skirt' if k in HEM else '')+'.jpg'; t=json.loads(json.dumps(base)); t['tries']=0
    t['scene']='the battle in the game: Nyx runs'; t['his_yes']='Nyx as sharp as Vega (72)'; t['method']="today's running picture drawn again with the sheet, model replicate:google/nano-banana-3"
    t['refs'][0]={'file':B+f,'take':'pose, place and size','ignore':'its soft lines'}
    t['holds']=[{'thing':'heavy energy cannon','carried_by':'her right hand from above on the carrying handle','touches':'her right hand, its back end at her waist','points':'to the right and a little up','in_front':'her hand and sleeve','behind':'the green'}]
    t['prompt']=head+' The pose: '+p+(HAIR if k not in ('in','out') else '')+GUN+(HAND if k in ('in','out') else FREE if k=='00' else SAME)+(DOWN if k in HEM else SKIRT)+tail
    if k=='00': t['refs'].append({'file':B+'art/characters/nyx/run/look-empty-grip.jpg','take':'the bare grip at the back of the cannon','ignore':'everything else'})
    elif k not in ('in','out'): t['refs']=[t['refs'][0],{'file':B+'art/characters/nyx/run/right-00.jpg','take':'line, colour, looks, how she carries the cannon in this run, her skirt, the bare grip','ignore':'her legs, her left arm, where her hair flies'},t['refs'][2],{'file':B+'art/characters/nyx/stance/neutral.jpg','take':'her clothes from behind','ignore':'the pose, both hands, the hair'}]; t['prompt']=t['prompt'].replace('nothing of the hair of the SECOND picture','nothing of the hair of the FOURTH picture').replace('exactly the cut of the SECOND picture','exactly the cut of the FOURTH picture')
    json.dump(t,open(R+f'art/checks/tickets/{n}.json','w'),indent=1,ensure_ascii=False)
# 02: a third hand sat on the rear grip, everything else is good
t=json.load(open(R+'art/checks/tickets/nyx-run-02.json')); t['tries']=0; t['method']='faults of the finished drawing mended, nothing else'
t['refs'][0]={'file':B+'art/characters/nyx/run/right-02-a.jpg','take':'everything but the hand on the rear grip','ignore':'the hand on the rear grip'}
t['prompt']="Keep the FIRST picture exactly as it is: the same drawing of the same woman seen from behind, same pose, same place and size, same lines and colours, same hair, same green ground. Change only this. She has three hands by mistake: one on the carrying handle on top of the cannon, one at the end of her left arm, and a third one on the black rear grip of the cannon, between her jacket and the cannon. Take this third hand away, thumb, fingers and glove. The rear grip is a bare black handle, the green ground is seen in the gap behind it, exactly as in the SECOND picture, the same run a moment earlier. The other two hands stay. The design of the cannon is shown by the close-ups on the THIRD picture, her complete reference sheet; the FOURTH picture shows her clothes, nothing of its hands. One head, two ponytails, two arms, two hands, two legs, two boots, one weapon. Flat solid pure green background, no shadow, no glow, nothing cut off, no writing."
json.dump(t,open(R+'art/checks/tickets/nyx-run-02-m.json','w'),indent=1,ensure_ascii=False)
