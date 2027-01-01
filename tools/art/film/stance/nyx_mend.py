# Nyx's fall: what is wrong in a finished drawing is mended, everything else stays. nyx_mend.py
import json,sys
R='/home/user/project-vega/'; B='https://raw.githubusercontent.com/stephenpeaster-HollowMarch/project-vega/claude/wave3-01/'; N=B+'art/characters/nyx/'
KEEP="Keep the FIRST picture exactly as it is: the same drawing of the same woman seen from behind, same pose, same place and size, same lines and colours, same hair, same green ground. Change only this. "
GRIP="Nobody holds the cannon: skin-coloured finger strips were left on its rear grip by mistake. Take them away, the grip is empty and completely black, green ground is seen through the gap behind it. "
GLOVE="Her gloves are pure BLACK leather over the whole back of the hand, no brown, no bare patches, bare fingertips only. "
LOOK="One head, two ponytails, two arms, two hands, two legs, two boots, one weapon. Flat solid pure green background, no shadow, no glow, nothing cut off, no writing."
SHEET=" The design of the cannon and the gloves is shown by the close-ups on the THIRD picture, her complete reference sheet, and by the FOURTH picture, nothing of their poses. "
LIKE="Draw the whole cannon again with exactly the parts it has in the SECOND picture: smooth purple body with the four-bar window, the vent plate, the clean round drum below, the two open rails with the glowing channel, the glowing hose, the carrying handle standing up on top, the black grip and the purple cap at its rear end. It lies at exactly the same place, same size and same angle as in the FIRST picture. "
J={'13':(GRIP+GLOVE,'stance/neutral.jpg'),'14':(GRIP+GLOVE,'stance/neutral.jpg'),'08':("The rear grip of the cannon beside her thigh is black with her thumb and fingers of the left hand hidden: take away the gold and skin-coloured pieces on it, the grip is plain black. "+GLOVE,'stance/neutral.jpg'),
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
