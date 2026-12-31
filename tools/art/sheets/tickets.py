#!/usr/bin/env python3
"""Full character reference sheets (Stephen, December 31, number 130 of the queue). One ticket per sheet, all from the same recipe.
 tickets.py <name> ...   writes art/checks/tickets/sheet-<name>.json and prints what has to be sent"""
import json, os, sys
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
U = 'https://raw.githubusercontent.com/stephenpeaster-HollowMarch/project-vega/claude/wave3-01/'
YES = 'I trust you to make these for all the enemies and existing items and things. Go ahead and make it for all of them.'
# who: pictures, the design in words, six poses, four expressions, five details
WHO = {
 'raider': (['art/enemies/raider/sheet.jpg'],
  'a red armored robot soldier with red plates over a black grey body, round shoulder plates with one screw, a red helmet with two short pointed horns, a glowing yellow V shaped visor, a small round grey hatch on the forehead, dark hands with five fingers, red boots, no weapon at all',
  'running at full speed; a straight punch with the right fist; reaching forward with both open hands; high in the air in a wide jump with both arms up; crouching with one hand on the ground; flung backward through the air by a hit',
  'calm with an even visor, furious with a narrow burning visor, surprised with a wide visor, switched off with a dark visor',
  'the helmet from the side, the shoulder plate with its screw, the open hand, the chest plate, the boot'),
 'runner': (['art/enemies/runner/sheet.jpg'],
  'a slim, fast black robot with yellow warning stripes on the shoulders, chest, arms and legs, a narrow black helmet with ONE single upright yellow fin at the ear on its right side only (the left side of the picture when seen from the front) and orange red eyes, one big glowing orange red bomb core in the middle of the chest, bare black hands with five fingers, light running shoes, no weapon at all',
  'sprinting low and fast; jumping over an obstacle; diving forward with both arms stretched out; skidding to a stop; pressing both hands on the glowing bomb core; the last moment before the explosion with the core blazing and the arms spread wide',
  'calm with dim eyes, attacking with narrow bright eyes, overheated with wide blazing eyes, switched off with dark eyes',
  'the bomb core in the chest, the helmet with its fin from the side, the striped shoulder, the open hand, the running shoe'),
 'mantis': (['art/enemies/mantis/sheet.jpg'],
  'a slim purple robot mantis on two legs, as tall as a person, exactly two arms, and each arm ENDS in one long curved scythe blade with a glowing green edge that is folded down at the elbow like the front leg of a praying mantis; it has NO hands and NO fingers anywhere, two thin antennae, large slanted green eyes, green slits on the armor, a pointed abdomen with green vents behind it, clawed feet, two legs, no wings',
  'running with both blades drawn back; slashing downward with one blade; both blades crossed in front of the chest; leaping with both blades raised; crouching low like a hunting mantis; flung backward by a hit',
  'calm with even eyes, furious with narrow blazing eyes, listening with the head tilted and the antennae forward, switched off with dark eyes',
  'the scythe blade with its green edge, the head with its antennae from the side, the clawed foot, the abdomen with its vents, the shoulder plate'),
 'crawler': (['art/enemies/crawler/sheet.jpg'],
  'a low, wide robot beetle in purple armor with one big round green eye in the middle of the front, a domed shell with cone spikes that have green tips, exactly six jointed legs with sharp ends, small pincers under the eye, no arms and no head on a neck',
  'walking with three legs lifted; rearing up on its hind legs; charging with the shell lowered; pressed flat on the ground behind its shell; leaping forward; lying on its back with the legs in the air',
  'the eye calm, the eye narrow and furious behind its lid, the eye wide open and blazing, the eye dark and switched off',
  'the big eye, one spike with its green tip, one jointed leg, the pincers, the edge of the shell'),
 'wasp': (['art/enemies/wasp/sheet.jpg'],
  'a purple robot soldier with a wasp head, slanted green eyes, two antennae, exactly four see-through green wings with dark veins, one glowing green spike blade on each forearm: the arms END in the spikes, there are NO hands and NO fingers anywhere, two legs, and a striped abdomen with a sting behind the legs, no crown, no gun',
  'hovering with the wings spread; diving steeply with both spikes forward; stabbing with the right spike; turning in the air with the legs pulled up; landing on one knee; tumbling backward from a hit',
  'calm with even eyes, furious with narrow blazing eyes, watching with the antennae forward, switched off with dark eyes',
  'one wing with its veins, the spike blade on the forearm, the head from the side, the abdomen with its sting, the clawed foot'),
 'worker': (['art/enemies/worker/sheet.jpg'],
  'a stocky dark iron worker robot with a yellow helmet and a wide orange visor, yellow shoulder plates with black warning stripes, small exhaust pipes on the back, ONE round saw blade on its right arm, ONE grabber claw on its left arm, yellow knee plates, rust and scratches, heavy boots',
  'marching with heavy steps; swinging the saw down from above; pushing the saw forward; grabbing with the claw; bracing itself with bent knees; flung backward by a hit',
  'calm with an even visor, furious with a narrow burning visor, surprised with a wide visor, switched off with a dark visor',
  'the round saw blade and how it is fixed to the arm, the grabber claw, the helmet with its visor from the side, the striped shoulder plate, the exhaust pipes on the back'),
 'brute': (['art/enemies/brute/sheet.jpg'],
  'a huge round dark iron robot with a glowing furnace grate in its belly, a small helmet with orange eyes sunk between huge shoulders, exactly two smoking chimneys on the back, yellow forearms with black warning stripes, big iron fists with five fingers, short thick legs with yellow plates, rivets and rust, no neck, no tools',
  'stamping forward; smashing both fists into the ground; a wide swing with the right fist; charging with the shoulder; beating its own chest while the furnace blazes; falling backward heavily',
  'calm with dim eyes, furious with narrow blazing eyes, straining with fire in the eyes and steam from the helmet, switched off with dark eyes',
  'the furnace grate in the belly, the two chimneys, the iron fist, the helmet between the shoulders, the short thick leg'),
 'racer': (['art/enemies/racer/sheet.jpg'],
  'a dark iron robot on ONE big studded black wheel instead of legs, held by a yellow fork, one round orange eye in a yellow helmet, a yellow chest with black warning stripes, one short exhaust pipe at the back of the head, exactly two arms, and each arm ENDS in one spinning steel drill; it has NO hands, NO fingers and NO legs anywhere',
  'racing forward leaning far over the wheel; leaning into a sharp curve; ramming with both drills forward; striking down with the right drill; jumping off the ground with the wheel in the air; crashing and tipping over backward',
  'calm with an even eye, furious with a narrow burning eye, surprised with a wide eye, switched off with a dark eye',
  'the drill and how it is fixed to the arm, the studded wheel in its fork, the round eye, the striped chest, the exhaust pipe'),
 'hive-queen': (['art/bosses/hive-queen/sheet.jpg'],
  'the Hive Queen, a giant robot wasp queen with deep purple armor plates and dark grey joints, a small head with big glowing green eyes, a third green gem on the forehead and a crown of long curved purple antennae, exactly FOUR see-through bright green insect wings with dark veins, two large above and two small below, broad shoulders with green lights, two arms with small claws, on each forearm ONE huge curved scythe blade, purple with a glowing green edge, and instead of legs a big striped wasp abdomen with glowing green slits and side spikes that ends in a stinger. She hovers. She has NO legs',
  'hovering proudly with all wings spread; a wide slash with the right scythe; both scythes crossed in front of her; diving forward with the stinger below; screaming with the wings folded up high; thrown back and sinking',
  'calm and proud, furious with narrow blazing eyes, screaming with open jaws, defeated with dim eyes',
  'the crown of antennae, the scythe blade and how it is fixed to the forearm, one large wing with its veins, the stinger at the end of the abdomen, the shoulder with its green lights'),
 'thresher': (['art/bosses/thresher/sheet.jpg'],
  'the Thresher, a giant heavy works robot exactly as in the first picture, with its yellow and dark iron plates, black warning stripes, glowing orange furnace chest, small sunken head with orange eyes, the arched black hydraulic arms above both shoulders, long heavy arms with yellow forearms and dark hands, thick yellow legs and dark feet',
  'stamping forward; smashing both fists into the ground; a wide swing with the right arm; bending forward and roaring while the furnace blazes; bracing behind both raised forearms; down on one knee, damaged',
  'calm with dim eyes, furious with narrow blazing eyes, overheated with fire in the eyes, switched off with dark eyes',
  'the furnace chest, the hydraulic arm above the shoulder, the hand, the head between the shoulders, the foot'),
 'soldier': (['art/characters/soldier/ref-front.jpg', 'art/characters/soldier/back-try2.jpg'],
  'the blue soldier of our own side with royal blue plates over a dark grey body, big round shoulder plates with one screw, a blue helmet with two short pointed horns, a glowing yellow V shaped visor and a small grey hatch on the forehead, dark grey hands with five fingers, blue boots with dark soles. The second picture shows how his back is built. In the top row his hands are empty. In the poses he has ONE dark grey rifle with cyan light strips, held right: one hand on the grip, the other under the barrel, the stock at the shoulder',
  'running with the rifle held across the chest; standing and firing with the rifle at the shoulder; kneeling and firing with the rifle at the shoulder; cheering with the rifle raised in one hand; helping with an open hand stretched out and the rifle in the other hand; flung backward by a hit while the rifle flies loose',
  'calm with an even visor, determined with a narrow visor, happy with a visor curved upward, switched off with a dark visor',
  'the rifle alone from the side, the helmet from the side, the shoulder plate with its screw, the hand around the grip of the rifle, the boot'),
 'heavy-laser': (['art/characters/soldier/special/laser_3.jpg'],
  'the heavy laser soldier of our own side with royal blue armor with gold trim over a dark grey body, a blue helmet with two pointed golden horns and a glowing yellow V shaped visor, big shoulder plates with golden edges, a backpack with TWO glowing cyan energy tanks above the shoulders, a golden belt buckle, blue boots, and ONE big heavy laser cannon with a glowing cyan barrel, carried low in front of the hips with both hands and joined to the backpack by one dark hose',
  'walking with the cannon at the hip; firing a cyan beam with the legs braced wide; turning with the cannon to the side; kneeling with the cannon resting on the knee; raising the cannon in triumph; thrown backward by a hit with the cannon still in his hands',
  'calm with an even visor, determined with a narrow visor, happy with a visor curved upward, switched off with a dark visor',
  'the laser cannon alone from the side, the two energy tanks on the back, the hose and how it joins the cannon, the helmet with its golden horns, the hand on the grip of the cannon'),
 'back-mortar': (['art/characters/soldier/special/mortar_1.jpg'],
  'the back mortar soldier of our own side with royal blue armor with gold trim over a dark grey body, a blue helmet with two pointed golden horns and a glowing yellow V shaped visor, big shoulder plates with golden edges, ONE thick grey mortar tube with an orange glowing mouth fixed on his back, pointing up over his right shoulder, held by two straps that he grips with both hands, grey shells with a golden ring hanging at both hips, a golden belt buckle, blue boots',
  'marching with both hands on the straps; bending forward and firing a shell from the tube over his shoulder; kneeling with one fist on the ground while the tube fires; handing a shell up to the tube; cheering with one fist raised; thrown backward by a hit',
  'calm with an even visor, determined with a narrow visor, happy with a visor curved upward, switched off with a dark visor',
  'the mortar tube and how it is fixed on the back, one shell with its golden ring, the hands on the straps, the helmet with its golden horns, the shells at the hip'),
}
def prompt(d):
    _, look, poses, faces, bits = d
    calm = 'standing calmly on all six legs' if 'six jointed legs' in look else 'all standing upright in the same calm pose with the arms slightly away from the body'
    heads = 'four close-ups of the front with the eye' if 'six jointed legs' in look else 'four heads'
    return f"""One finished, professional character reference sheet of ONE character, laid out by a graphic designer: a clean model sheet on a plain very light grey background, wide format.
The character is exactly the one in the first picture, a single design, never changed: {look}. Same design, same proportions, same colours and the same number of parts in every single drawing on the sheet.
TOP HALF, the 360 degree view: FIVE large full figures side by side in one row, all exactly the same height, feet on one line, {calm}: 1 from the front, 2 three-quarter from the front, 3 exactly from the side, 4 three-quarter from the back, 5 exactly from the back.
BOTTOM LEFT, the poses: six smaller full figures in action, every one clearly different from the others, each with free space around it: {poses}.
BOTTOM MIDDLE, the expressions: {heads} in a row, large and close: {faces}.
BOTTOM RIGHT, the signature details: five close-ups, each in its own thin framed box: {bits}.
Hand-drawn 2D anime style, cel shading with two to three flat steps of colour, bold dark ink outlines, the same soft light from the upper left everywhere, no cast shadows on the background. Nothing overlaps, nothing is cut off by the edge.
There is absolutely NO writing on the sheet: no title, no letters, no numbers, no labels, no arrows, no logo, no watermark."""
def write(n):
    d = WHO[n]; f = os.path.join(R, 'art/checks/story.json'); s = json.load(open(f)); scene = 'reference sheet: ' + n
    if scene not in s: s[scene] = {n: ''}; json.dump(s, open(f, 'w'), indent=1)
    t = dict(scene=scene, purpose='reference', his_yes=YES, method='one sheet from the approved design', tries=0, subjects=[dict(who=n, state='', side='all around')],
             refs=[dict(file=U + p, take='the design, every part of it', ignore='the background and the pose') for p in d[0]], holds=[], look=[], set=[], prompt=prompt(d))
    g = os.path.join(R, 'art/checks/tickets/sheet-%s.json' % n)
    if os.path.exists(g): t['tries'] = json.load(open(g)).get('tries', 0)
    json.dump(t, open(g, 'w'), indent=1); print('[sheet-%s] ' % n + t['prompt'])
if __name__ == '__main__': [write(n) for n in sys.argv[1:] or WHO]
