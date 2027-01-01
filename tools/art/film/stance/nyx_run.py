# Nyx's run (number 9 of the list: as sharp as Vega): one order for each pose of today's run. nyx_run.py writes the tickets.
import json
R='/home/user/project-vega/'; B='https://raw.githubusercontent.com/stephenpeaster-HollowMarch/project-vega/claude/wave3-01/'
base=json.load(open(R+'art/checks/tickets/nyx-gu-028.json')); head=base['prompt'][:base['prompt'].index(' The pose:')].replace(' Her short skirt always covers her hips.',''); tail=base['prompt'][base['prompt'].index(' One head, two ponytails'):]
# Her skirt stays down (me, January 1): in the soft film it flies up and shows her from below. That is not drawn.
SKIRT=' ONE THING IS DIFFERENT from the first picture: her skirt does not fly up. It is longer than there: its hem lies in the middle of her thighs all the way round, well below her seat, and only the hem swings. Seen through the skirt her black bodysuit has exactly the cut of the SECOND picture. No shorts. Her bare thighs have no strap and no band.'
HAIR=' Her head is where it is in the FIRST picture and turned a little to the right, with ONE cap of hair. Two black clips sit high on it, one on each side, and from each clip one ponytail swings back to the LEFT with the run, the nearer one in front of the farther one. There is no hair hanging on the right side of her head, and nothing of the hair of the SECOND picture is laid over it.'
HAND=' Her left hand holds the grip at the back of the cannon, its forearm passes in front of her waist.'
FREE=' The grip at the back of the cannon is EMPTY: only the bare black grip, no hand, no thumb, no finger and no skin colour on it, exactly as in the FOURTH picture, a close-up of the cannon. The left hand on the grip in the SECOND picture is NOT drawn.'
GUN=' Her right hand in the black glove holds the cannon from above by its carrying handle, the cannon hangs at her right hip, its back end at her waist, the barrel points to the right and a little up.'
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
for k,p in POSE.items():
    n='nyx-run-'+k; f=f'art/characters/nyx/run/guide-right-{k}.jpg'; t=json.loads(json.dumps(base)); t['tries']=0
    t['scene']='the battle in the game: Nyx runs'; t['his_yes']='Nyx as sharp as Vega (72)'; t['method']="today's running picture drawn again with the sheet, model replicate:google/nano-banana-3"
    t['refs'][0]={'file':B+f,'take':'pose, place and size','ignore':'its soft lines'}
    if k not in ('in','out'): t['refs'].append({'file':B+'art/characters/nyx/run/look-empty-grip.jpg','take':'the bare grip at the back of the cannon','ignore':'everything else'})
    t['holds']=[{'thing':'heavy energy cannon','carried_by':'her right hand from above on the carrying handle','touches':'her right hand, its back end at her waist','points':'to the right and a little up','in_front':'her hand and sleeve','behind':'the green'}]
    t['prompt']=head+' The pose: '+p+(HAIR if k not in ('in','out') else '')+GUN+(HAND if k in ('in','out') else FREE)+SKIRT+tail; json.dump(t,open(R+f'art/checks/tickets/{n}.json','w'),indent=1,ensure_ascii=False)
