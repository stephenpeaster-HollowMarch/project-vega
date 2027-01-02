# The rest of Vega's running step to the right (203). One grey doll for each moment, acted out in 3D with the hold he approved; looks come from the finished first drawing (p00).
import json
R='/home/user/project-vega/'; U='https://raw.githubusercontent.com/stephenpeaster-HollowMarch/project-vega/claude/wave3-01/'; V='art/characters/vega/'
NEAR='her right leg, the one nearer to us'; FAR='her left leg, the one behind it'
LEGS={1:'%s, stands nearly straight under her with the boot flat on the ground. %s, trails: the knee points down, the lower leg goes back to the left, the boot is lifted behind her'%(FAR,NEAR),
2:'%s, stands straight under her, the boot flat on the ground. %s, swings forward: its knee is beside the other knee, the lower leg lies level, the boot is in the air behind her at the left'%(FAR,NEAR),
3:'%s, stands under her, the boot flat on the ground. %s, swings through: its knee is already in front of the other leg, the lower leg lies level and covers the other shin, the boot is in the air at the left'%(FAR,NEAR),
4:'%s, pushes off: it slants down to the left, the boot on the ground. %s, swings forward: the knee is lifted in front of her at the right, the lower leg hangs back from it, the boot is in the air'%(FAR,NEAR),
5:'%s, is stretched back to the left and pushes off with the front of the boot. %s, is lifted in front of her: the thigh points to the right and down, the lower leg goes back down to the left, the boot is in the air'%(FAR,NEAR),
6:'%s, is stretched far back to the left, only the toe of the boot touches the ground. %s, reaches forward to the right, the knee bent, the boot is in the air'%(FAR,NEAR),
7:'%s, is stretched far back to the left, the boot leaves the ground, its sole begins to show. %s, reaches forward to the right, the lower leg nearly upright, the boot just above the ground'%(FAR,NEAR),
8:'%s, is stretched back to the left in the air, the sole of the boot shows. %s, is in front at the right and is about to land on the heel, toe a little raised'%(FAR,NEAR),
9:'%s, is back at the left in the air, the sole of the boot shows. %s, is in front at the right, its boot has just landed flat on the ground'%(FAR,NEAR),
10:'%s, is behind her at the left, the boot lifted, its sole shows. %s, carries her, knee bent, the boot flat on the ground'%(FAR,NEAR),
11:'%s, swings forward: its knee is close to the other knee, the boot is lifted behind her at the left. %s, carries her, knee bent, the lower leg slants down to the left, the boot flat on the ground'%(FAR,NEAR),
12:'%s, swings through behind the other leg, its boot is in the air behind the shin of the other leg and partly covered by it. %s, carries her, knee bent, the lower leg slants down to the left, the boot on the ground'%(FAR,NEAR),
13:'%s, swings forward: its knee is in front of her at the right, its lower leg and boot are mostly covered by the other boot. %s, slants down to the left and pushes off, the boot on the ground'%(FAR,NEAR),
14:'%s, reaches forward under her, the lower leg nearly upright, the boot just above the ground. %s, is stretched back to the left, the heel lifts, the front of the boot is on the ground'%(FAR,NEAR),
15:'%s, is in front, the boot just above the ground. %s, is stretched back to the left, the boot has left the ground, its sole begins to show'%(FAR,NEAR)}
base=json.load(open(R+'art/checks/tickets/vega-run-hold-02-orange.json'))
def name(k): return 'vega-run-hold-p%02d'%k
def ticket(k):
    t=json.loads(json.dumps(base)); t['tries']=0; t.pop('done',None); t['his_yes']='January 2, about 12:26 AM, pop-up: "Yes, draw the rest (Recommended)"'; t['method']='grey doll of this moment first, the finished first drawing second'
    g=V+'run3/guide/p%02d.jpg'%k
    t['refs']=[{'file':U+g,'take':'only where everything is: head, body, arms, hands, cannon, legs, boots, braid, the size and the place in the picture','ignore':'that it is grey, its face, its clothes, its blue-grey background'},
     {'file':U+V+'run3/first-final.jpg','take':'how she looks: every part of her clothes, hair, skin, gloves, cannon, the line, the colours, the light','ignore':'the position of her legs and the background'},
     {'file':U+V+'sheet.jpg','take':'the design of her clothes, boots and cannon','ignore':'the poses and the layout'},
     {'file':U+V+'stance/looks-from-behind.jpg','crop_of':V+'stance/neutral.jpg','take':'how her clothes look from behind','ignore':'the grey areas, they are covered on purpose; the pose'}]
    for l in t['look']: l['view']=g; l['there']=l['picture']
    t['look']+= [{'what':'legs and boots','picture':[.02,.48,.66,.98],'view':g,'there':[.02,.48,.66,.98]}]
    t['prompt']=("Draw the woman of the SECOND picture in the pose of the FIRST picture. She runs to the right with her cannon on her shoulder, this is the next moment of the same run. "
    "THE FIRST PICTURE is a grey doll and only the guide for the pose: head, body, arms, both hands, the cannon, both legs and both boots are exactly where the doll has them, at the same size and the same place in the picture. Take nothing of its grey colours. "
    "HER LEGS: "+LEGS[k][0].upper()+LEGS[k][1:]+". Both knees bend forward like human knees. Exactly two legs and two boots. "
    "THE HOLD is the same as in the SECOND picture: the stock of the cannon rests on top of her right shoulder beside her head. Her right hand is closed round the pistol grip, the index finger lies straight along the outside of the trigger guard. Her left palm is under the barrel just before the thick drum, its four fingers come up on our side. The cannon points to the right and a little up. Exactly two arms and two hands. "
    "HER LOOKS are exactly those of the SECOND picture, part by part: silver white tousled hair, the thick braid with its gold cuff, the black headset with the glowing orange ring, the cropped jacket of deep orange mesh with two black chevrons on the sleeve, black collar, cuffs and hem, the dark top showing through at the back, black shorts, belt with two gold buckles, a pouch on each hip, black fingerless gloves, bare brown legs, black lace-up boots to below the knee, the black cannon with gold trim and glowing orange vents. Warm brown skin, the same everywhere. "
    "Crisp dark ink outlines all the way round her and flat steps of cel shading, light from above, exactly the same hand as the SECOND picture. The background is fully transparent. No shadow, no ground, no writing, nothing grey.")
    return t
if __name__=='__main__':
    for k in LEGS: json.dump(ticket(k),open(R+'art/checks/tickets/%s.json'%name(k),'w'),indent=1)
    print(len(LEGS),'orders written')
