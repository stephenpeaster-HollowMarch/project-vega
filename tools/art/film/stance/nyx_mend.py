# Nyx's fall: what is wrong in a finished drawing is mended, everything else stays. nyx_mend.py
import json,sys
R='/home/user/project-vega/'; B='https://raw.githubusercontent.com/stephenpeaster-HollowMarch/project-vega/claude/wave3-01/'; N=B+'art/characters/nyx/'
KEEP="Keep the FIRST picture exactly as it is: the same drawing of the same woman seen from behind, same pose, same place and size, same lines and colours, same hair, same green ground. Change only this. "
GRIP="Nobody holds the cannon: skin-coloured finger strips were left on its rear grip by mistake. Take them away, the grip is empty and completely black, green ground is seen through the gap behind it. "
GLOVE="Her gloves are pure BLACK leather over the whole back of the hand, no brown, no bare patches, bare fingertips only. "
LOOK="One head, two ponytails, two arms, two hands, two legs, two boots, one weapon. Flat solid pure green background, no shadow, no glow, nothing cut off, no writing."
SHEET=" The design of the cannon and the gloves is shown by the close-ups on the THIRD picture, her complete reference sheet, and by the FOURTH picture, nothing of their poses. "
LIKE="Draw the whole cannon again with exactly the parts it has in the SECOND picture: smooth purple body with the four-bar window, the vent plate, the clean round drum below, the two open rails with the glowing channel, the glowing hose, the carrying handle standing up on top, the black grip and the purple cap at its rear end. It lies at exactly the same place, same size and same angle as in the FIRST picture. "
J={'10':("The cannon is falling, nobody holds it any more: gold and skin-coloured pieces were left on its rear grip beside her right boot by mistake. Take them away, the grip is plain black and empty. "+GLOVE,'stance/neutral.jpg'),'13':(GRIP+GLOVE,'stance/neutral.jpg'),'14':(GRIP+GLOVE,'stance/neutral.jpg'),'08':("The rear grip of the cannon beside her thigh is black with her thumb and fingers of the left hand hidden: take away the gold and skin-coloured pieces on it, the grip is plain black. "+GLOVE,'stance/neutral.jpg'),
'17':(LIKE+GRIP+GLOVE,'fall/14.jpg'),'24':(LIKE+GRIP+GLOVE,'fall/17.jpg'),'29':(LIKE+GRIP+GLOVE,'fall/17.jpg'),'35':(LIKE+GRIP+GLOVE,'fall/17.jpg')}
for n,(w,second) in J.items():
    t=json.load(open(R+f'art/checks/tickets/nyx-fall-{n}.json')); t['tries']=1; t['method']='faults of the finished drawing mended, nothing else'; t['prompt']=KEEP+w+SHEET.strip()+' '+LOOK
    t['refs']=[{'file':N+f'fall/{n}.jpg','take':'everything but the faults','ignore':'the finger strips and the brown of the gloves'},{'file':N+second,'take':'the cannon','ignore':'the pose'},{'file':B+'art/sheets/nyx.jpg','take':'her complete design and the close-ups of cannon and glove','ignore':'the poses and the layout'}]+([] if second.startswith('stance') else [{'file':N+'stance/neutral.jpg','take':'her looks from behind and the cannon','ignore':'the pose'}])
    if second.startswith('stance'): t['prompt']=t['prompt'].replace('and by the FOURTH picture, nothing','and by the SECOND picture, nothing')
    json.dump(t,open(R+f'art/checks/tickets/nyx-fall-{n}-m.json','w'),indent=1,ensure_ascii=False)
# 35: the cannon does not move once it lies: exactly where the drawing before has it
t=json.load(open(R+'art/checks/tickets/nyx-fall-35-m.json')); t['tries']=2
t['prompt']=KEEP+LIKE.split(' It lies')[0]+" The cannon has not moved since the SECOND picture: it lies at exactly the place in the picture where the SECOND picture has it, same size, same angle, same height, its round drum on the ground; only her own boot covers a little of its rear end. Nobody holds it, the black grip is empty. "+GLOVE+SHEET.strip()+' '+LOOK
t['refs'][1]={'file':N+'fall/29.jpg','take':'the cannon and its place in the picture','ignore':'the pose'}
json.dump(t,open(R+'art/checks/tickets/nyx-fall-35-n.json','w'),indent=1,ensure_ascii=False)
# it kept its own cannon twice: first her without it, then the cannon of 29 laid beside her
FREE=LOOK.replace('two boots, one weapon','two boots, NO weapon')
t=json.load(open(R+'art/checks/tickets/nyx-fall-35-m.json')); t['tries']=1; t['method']='two steps: first she alone without the cannon, then the cannon of the drawing before laid beside her'
t['prompt']=KEEP+"Take the whole cannon away: nothing of it is left, no grip, no drum, no handle. Where it lay there is only flat green ground. Her right boot, which was partly behind it, is seen whole, its dark ribbed sole toward us like the sole of her left boot. Her right arm and hand stay exactly as they are, hanging free. "+GLOVE+"How she looks is shown by the SECOND picture (from behind) and the THIRD picture, her complete reference sheet, nothing of their poses. "+FREE
t['refs']=[t['refs'][0],{'file':N+'stance/neutral.jpg','take':'her looks from behind','ignore':'the pose and the cannon'},t['refs'][2]]
json.dump(t,open(R+'art/checks/tickets/nyx-fall-35-o.json','w'),indent=1,ensure_ascii=False)
t=json.load(open(R+'art/checks/tickets/nyx-fall-35-o.json'))
t['prompt']=KEEP+"Add her cannon, lying on the ground to the right of her. Take it from the SECOND picture exactly as it lies there: the same cannon with every part, at the same place in the picture, the same size, the same angle: round drum on the ground, purple cap and black grip at the left end just right of her right boot, carrying handle standing up on top, barrel with the glowing channel to the right. Nobody holds it, the grip is empty. It lies in front of the tip of nothing: her right boot and her hanging right hand stay whole and in front of it. The design of the cannon is shown by the close-ups on the THIRD picture, her complete reference sheet, and by the FOURTH picture, nothing of their poses. "+LOOK
t['prompt']=t['prompt'].replace("It lies in front of the tip of nothing: her","Her")
t['refs']=[{'file':N+'fall/alone-35.jpg','take':'everything','ignore':'nothing'},{'file':N+'fall/29.jpg','take':'the cannon and its place in the picture','ignore':'the woman and her pose'},t['refs'][2],{'file':N+'stance/neutral.jpg','take':'her looks from behind and the cannon','ignore':'the pose'}]
json.dump(t,open(R+'art/checks/tickets/nyx-fall-35-p.json','w'),indent=1,ensure_ascii=False)
# it lay a hand too far to the right
t=json.load(open(R+'art/checks/tickets/nyx-fall-35-p.json')); t['tries']=2
t['prompt']=KEEP+"Her cannon lies too far away from her. Move the whole cannon to the LEFT by the width of her hand, in the same size, the same angle and the same height, with every part as it is: its purple cap now lies directly beside her right boot, a little behind the edge of the boot, and the top of its black grip is just below the fingertips of her hanging right hand, exactly as in the SECOND picture. Nobody holds it. The design of the cannon is shown by the close-ups on the THIRD picture, her complete reference sheet, and by the FOURTH picture, nothing of their poses. "+LOOK
t['refs'][0]={'file':N+'fall/far-35.jpg','take':'everything','ignore':'how far away the cannon lies'}
json.dump(t,open(R+'art/checks/tickets/nyx-fall-35-q.json','w'),indent=1,ensure_ascii=False)
