# The eight missing drawings of each side of Vega's run (number 9): the poses of the study film between today's drawings. Writes one ticket each.
import json,sys
R='https://raw.githubusercontent.com/stephenpeaster-HollowMarch/project-vega/claude/wave3-01/art/characters/vega/'; T='art/checks/tickets/'
LOOK={1:0,3:2,5:4,7:8,9:10,11:10,13:12,15:0}
# seen from behind, she runs to the right; for the left all sides are exchanged
POSE={
1:"One leg stands: its boot is flat on the ground, the lowest thing in the picture, a little to the LEFT of her hips. Its thigh is mostly behind the other thigh, and its lower leg goes unbroken from the knee down into the boot: no gap anywhere. The other leg swings forward: its knee points to the RIGHT and down, its lower leg is level and its boot points back to the LEFT.",
3:"The back leg pushes: almost straight, slanting down to the LEFT, its boot on the ball of the foot, the heel just lifts, the lowest thing in the picture. The other knee swings forward to the RIGHT, its boot hangs in the air beside the knee of the pushing leg.",
5:"She is just leaving the ground: the back leg is long and stretched down to the LEFT, only the tip of its boot is still low. The other leg reaches forward: knee to the RIGHT, lower leg hanging down, boot in the air, well above the other boot.",
7:"The front leg comes down and touches the ground: nearly straight, its boot lands to the RIGHT of her hips, heel first, the lowest thing in the picture. The other leg swings behind her: its lower leg is level, its boot points back to the LEFT, sole seen.",
9:"The front leg carries her: its knee is bent and gives way, its boot stands flat on the ground straight below her hips, the lowest thing in the picture. The other leg swings behind her, its lower leg level, its boot points back to the LEFT.",
11:"The standing leg drives: its knee still bent a little, it slants down to the LEFT, its boot flat on the ground, the lowest thing in the picture. The other leg passes BEHIND it: of it we see a piece of the boot behind the knee of the standing leg.",
13:"The leg that carried her is long and stretched down to the LEFT, only the tip of its boot is still low. The other leg swings through: it is partly behind the first thigh, its lower leg hangs down and its boot is in the air to the RIGHT of the first knee.",
15:"The front leg comes down and touches the ground: its thigh is mostly behind the other thigh, its lower leg goes unbroken down to the RIGHT into the boot, which lands heel first, the lowest thing in the picture: no gap anywhere between shorts, knee and boot. The other leg is behind her: its lower leg is level, its boot points back to the LEFT, sole seen."}
LEFT={
1:"One leg stands: its boot is flat on the ground, the lowest thing in the picture, a little to the RIGHT of her hips. The other leg swings forward in front of it: its knee points to the LEFT and down, its lower leg hangs slanting behind that knee, its boot is beside the knee of the standing leg.",
3:"The back leg pushes her off: long and stretched, slanting down to the RIGHT, its boot on the tip, the lowest thing in the picture. The other leg reaches forward: knee to the LEFT, its lower leg hangs down, its boot is in the air between the two legs.",
5:"Both boots are in the air, a wide stride: the back leg is stretched out to the RIGHT, its lower leg slants down to the right, sole seen. The front leg reaches to the LEFT, its lower leg hangs straight down.",
11:"The standing leg pushes: nearly straight, slanting down to the RIGHT, its boot on the ball of the foot, the heel just lifts, the lowest thing in the picture. The other leg passes BEHIND it, of it we see only a little between the knees.",
13:"Both boots are in the air, a wide stride: one leg is stretched back to the RIGHT, its lower leg slants down to the right, sole seen. The other leg comes forward from behind it: its thigh is hidden behind the first thigh, its lower leg goes unbroken down to the LEFT into the boot."}
def turn(s): return s.replace('LEFT','\0').replace('RIGHT','LEFT').replace('\0','RIGHT').replace(' left ','\1').replace(' right ',' left ').replace('\1',' right ')
def order(side,i):
    a,b=('right','left') if side=='right' else ('left','right')
    p=POSE[i] if side=='right' else LEFT.get(i) or turn(POSE[i])
    prompt=(f"Redraw the FIRST picture as a clean, finished, sharp drawing: the same woman seen from behind, running to the {a}, same pose, same place and size, hips, both legs and both boots exactly where they are there. It is a soft frame of a film: draw crisp dark ink outlines and flat steps of cel shading. "
     f"Her upper body exactly as in the SECOND picture, the same woman in the same run a moment apart, finished (her legs are left out there on purpose, they come from the FIRST picture alone): line, colours, hair, jacket, both arms, both hands and the CANNON with its open stock, pistol grip and three orange vents, held on her {a} shoulder in the same way, her head turned the same way, only moved with her body to where they are in the FIRST picture. The weapon in the FIRST picture is an old wrong one, do not draw it. Only the legs are new, and the braid flies back to the {b} as in the FIRST picture. "
     "Her complete design is on the THIRD picture, her reference sheet: silver white hair, ONE braid with gold bands, black headset, orange see-through MESH jacket with black ribbed cuffs and hem and two black chevrons on each sleeve, black crop top, black shorts, belt with gold loops, a pouch on each hip, bare thighs, tall black lace-up boots with gold buckles and thick ridged soles, black fingerless gloves. Nothing of its poses and layout. The FOURTH picture shows her from behind, only for her clothes, nothing of its pose. "
     f"THE POSE: {p} "
     "One head, two arms, two hands, two legs, two boots, one cannon, one braid. Both legs are complete from the shorts to the boots. The whole figure is in the picture. Flat solid pure green background, no shadow, no ground, no writing.")
    g=lambda f,t,n: {'file':R+f,'take':t,'ignore':n}
    return {'scene':'the battle in the game: Vega runs','purpose':'drawing for the game','his_yes':'Vega runs sharp and with weight (number 9 of his list, 72, 185)','method':'pose of the study film drawn again with the sheet, model replicate:google/nano-banana-3','tries':0,
     'subjects':[{'who':'vega','state':'','side':'from behind'}],
     'refs':[g(f'run/guide-{side}-{i:02d}.jpg','pose of hips and legs, place and size, where the braid flies','its soft lines and its old weapon'),g(f'run/look-upper-{side}-{LOOK[i]:02d}.jpg','line, colour, looks, arms, hands and cannon','that it has no legs'),g('sheet.jpg','her complete design','the poses and the layout'),g('stance/neutral.jpg','her looks from behind','the pose')],
     'holds':[{'thing':'cannon','carried_by':f'both hands, on her {a} shoulder','touches':'her shoulder and cheek side','points':f'to the {a} and a little up','in_front':'her glove and sleeve','behind':'her hair'}],'look':[],'set':[],'prompt':prompt}
for side in ('right','left'):
    for i in POSE: json.dump(order(side,i),open(T+f'vega-run-{side}-{i:02d}.json','w'),indent=1,ensure_ascii=False)
print('16 tickets')
