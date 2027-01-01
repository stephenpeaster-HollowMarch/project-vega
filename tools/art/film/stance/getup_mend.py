# One fault, one order: the finished drawing goes in, everything stays, one thing is mended. getup_mend.py
import json
R='/home/user/project-vega/'; B='https://raw.githubusercontent.com/stephenpeaster-HollowMarch/project-vega/claude/wave3-01/art/characters/vega/'
KEEP="Keep the FIRST picture exactly as it is: the same drawing of the same woman seen from behind, same pose, same place and size, same lines and colours, same cannon, same green ground. Change only ONE thing. "
LOOK=" How she looks is shown by the SECOND picture (from behind) and the THIRD (her complete reference sheet), nothing of their poses. One head, two arms, two hands, two legs, two boots, one braid, one weapon. Flat solid pure green background, no shadow, nothing cut off, no writing."
TWO="On her left sleeve there are THREE black chevrons, one too many. Her design has exactly TWO. Take the lowest of the three away and draw plain orange sleeve in its place. Not one other line changes."
STAY=" She stays in exactly this pose on exactly this place, she does not stand up."
M={n+'-c':(TWO+(STAY if n<'060' else ''),n) for n in ['017','019','021','023','025','033','037','039','041','043','069','071','073','075','0765','087','089','0905','091','095','097']}
MESH=" The whole back of her jacket stays as it is too: the big dark brown SEE-THROUGH MESH panel between her shoulder blades down to the black hem, its seams and the shadows in it. It is never filled with plain orange."
M.update({n+'-d':(TWO+MESH+(STAY if n<'060' else ''),n) for n in ['023','073','095','097']})
M['093-k']=("Her right hand is a little too high. Move it down along the right edge of the cannon by the length of one hand, to the height of her chin; the forearm follows. Nothing of the cannon changes: its flat stock end on top a little above her head stays the topmost thing, above it there is only green ground.",'093')
M['0905-k']=("She starts to rise out of her bent knees and pulls the cannon up: her right elbow points up to the right at the height of her shoulder and the cannon hangs from her right hand close to her right side, its stock end at her shoulder, its thick end at the middle of her thigh. Her knees are still bent a little, her belt, back, shoulders and head sit about one belt width higher than now. Both boots and both calves stay exactly where they are.",'089')
SAME=" The brown see-through mesh panel on the back of her jacket, both sleeves, the cannon, arms, legs and boots stay exactly as they are."
M['0755-b']=("Her braid. It is swinging: from the nape of her neck it falls down over the RIGHT half of her back, in a soft curve, and its tip with the golden ring hangs beside the right side of her waist, above the right belt pouch. Nothing of the braid is left on the left half of her back."+SAME,'0765')
M['084-b']=("Her braid. It no longer flies over her shoulder: from the nape of her neck it falls down over the LEFT half of her back in a soft curve, and its tip with the golden ring points to the lower left, beside her left elbow. Her left shoulder and left sleeve are free, with exactly TWO black chevrons."+SAME,'084')
M['093-n']=("She has pulled the cannon higher, by the length of her head. The same cannon, the same size, the same side toward us, still upright close to her right side and partly behind her right shoulder: its flat stock end is now exactly as high as the top of her head, its thick end as high as her belt, above its stock end there is a wide space of green ground. Her right elbow points to the lower right at the height of her shoulder blade, the forearm goes up, and the black fingerless glove holds the cannon at its right edge at the height of her shoulder.",'091')
M['084-c']=(TWO+MESH,'three-084')
if __name__=='__main__':
    for k,(w,n) in M.items():
        t=json.load(open(R+'art/checks/tickets/vega-gu-077.json')); t['prompt']=KEEP+w+LOOK; t['method']='one fault of the finished drawing mended, nothing else, model replicate:google/nano-banana-3'; t['tries']=1
        t['refs']=[{'file':B+f'getup/{n}.jpg','take':'everything but the one fault','ignore':'the one fault'},{'file':B+'stance/neutral.jpg','take':'her looks from behind, line and colour','ignore':'the pose'},{'file':B+'sheet.jpg','take':'her complete design','ignore':'the poses and the layout'}]
        json.dump(t,open(R+f'art/checks/tickets/vega-gu-{k}.json','w'),indent=1,ensure_ascii=False)
