#!/usr/bin/env python3
"""Boss 1, state one, for his full reference sheet: photographs of the one solid 3D body (tools/art/skin/views.gd, SHEET=1) painted over, so
that every arm is the same arm from every side. dread3d.py <side> writes the ticket and prints the prompt and the references in order."""
import json, os, sys
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))) + '/'; B = 'https://raw.githubusercontent.com/stephenpeaster-HollowMarch/project-vega/claude/wave3-01/'; V = 'art/bosses/dreadnought/'
ARMS = 'the round red collar at the elbow, the red forearm with its red pod and vent slots on the outer side, and the grey gatling cannon'
# From behind, forearms held forward look like fists (first try of January 1): there both cannons hang down, as in his approved view from behind.
LOW = '''Both arms hang down, the same on both sides: the grey elbow joint, the red forearm armour, and below it the grey gatling cannon pointing straight down, its steel mouth ring at the lower end. The red shapes on the outer side of each forearm are ARMOUR HOUSINGS, painted as in the THIRD picture: one smooth angular red box with a few dark vent slots and one plain round red drum on its outer side. They are not hands: no fist, no fingers, no knuckles, no thumb anywhere.'''
S = {
 'front': (V + 'phase1.jpg', 'exactly from the front', 'his approved front view', f'''Seen from the front: two small red fins between the horns, glowing orange eyes and an orange face plate, a small BRIGHT green gem on the forehead, three glowing yellow chevrons on the chest, a dark steel belly, one small orange light on each shoulder plate, a gold V under both knees, round grey discs at knees and ankles, three dark grey toes on each foot. BOTH arms are the same, one the mirror of the other: {ARMS} that points at us, its round steel mouth with a full ring of eight dark holes, four of them glowing softly orange.'''),
 'quarter': (V + 'views/p1-quarter.jpg', 'in three-quarter view from the front, he looks to the RIGHT of the picture', 'his approved three-quarter view', f'''Seen in three-quarter view: two small red fins between the horns, glowing orange eyes, a small BRIGHT green gem on the forehead, three glowing yellow chevrons on the chest, one small orange light on each shoulder plate, a gold V under both knees, round grey discs at knees and ankles, dark grey toes. Both arms carry the same things: {ARMS}, its round steel mouth with a full ring of eight dark holes, four of them glowing softly orange.'''),
 'side': (V + 'views/p1-side.jpg', 'exactly from the side, he looks to the RIGHT of the picture', 'his approved side view', f'''Seen from the side: one golden horn in front of the other, the side of the red helmet with one orange eye, the red shoulder plate with its golden spike and one small orange light, the near arm with {ARMS} pointing to the right, red thigh, knee and calf plates, big round grey discs at knee and ankle, dark grey toes at the right. No chevrons and no gem from the side.'''),
 'quarter-back': (V + 'views/p1-back.jpg', 'from behind in three-quarter view, he looks away from us to the RIGHT of the picture', 'his approved back view', f'''Seen from behind in three-quarter view: the back of the red helmet between the golden horns with its two small red fins, the golden shoulder spikes, the dark steel spine block with its vents and pipes between the red shoulder plates, red hip plates, the backs of red thighs and calves with their seams, dark joints, round grey discs at knees and ankles. {LOW} No face, no eyes, no gem, no chevrons from behind.'''),
 'back': (V + 'views/p1-back.jpg', 'exactly from behind', 'his approved back view', f'''Seen from behind: the back of the red helmet between the golden horns with its two small red fins, the golden shoulder spikes, the dark steel spine block with its vents and pipes between the red shoulder plates, red hip plates, the backs of red thighs and calves with their seams, dark joints, round grey discs at knees and ankles. {LOW} No face, no eyes, no gem, no chevrons from behind.''')}
def write(side, tries=0):
    view, how, what, parts = S[side]
    prompt = f'''Repaint the FIRST picture. The FIRST picture is a photograph of a rough 3D model of a red war robot, seen {how}. It decides the pose, the outline, the size, the camera and where every part is. Keep every part exactly where it is, edge on edge, at the same size. Nothing is moved, turned, added to the outline or taken away. Do not copy its blurry, smeared surface and its bluish steel.

Paint him the way the SECOND picture, his complete approved reference sheet, and the THIRD picture, {what}, show him: a crisp hand-drawn cartoon robot with clean dark ink lines round every armour plate, sharp panel lines, rivets and screws, and flat steps of colour. Deep red armour plates, neutral dark grey steel joints, golden horns and golden shoulder spikes. He is new and undamaged: no holes, no cracks, no scratches.

He has exactly TWO horns, as in the FIRST picture. Horns, shoulders, hips, knees and feet sit at exactly the same height in the picture as in the FIRST picture, and the feet end exactly where they end there. {parts}

Even, soft light from all sides, so that every plate shows its own true colour: no cast shadows, no glow on the surroundings, no smoke, no sparks, no fire, no sword, no shield, no hands. Plain flat very light grey background, nothing else in the picture. No text.'''
    PHOTO = 'sheet3d/phase1-%s-low-3d.jpg' if 'back' in side else 'sheet3d/phase1-%s-3d.jpg'
    t = {'scene': 'reference sheet: dreadnought-phase1', 'purpose': 'reference', 'his_yes': 'January 1, pop-up: three sheets of the boss from photographs of the solid body, start', 'method': '3D photograph of the one solid body painted over, ' + side + (', cannons lowered' if 'back' in side else ''), 'tries': tries,
     'subjects': [{'who': 'dreadnought', 'state': 'phase1', 'side': {'front': 'front', 'quarter': 'quarter-right', 'side': 'side-right', 'quarter-back': 'back', 'back': 'back'}[side]}],
     'refs': [{'file': B + V + PHOTO % side, 'take': 'pose, outline, size, camera, place of every part', 'ignore': 'its blurred surface and blue steel'}, {'file': B + V + 'sheet-phase1.jpg', 'take': 'how he looks', 'ignore': 'the poses, the writing, the boxes'}, {'file': B + view, 'take': 'how each plate looks from this side', 'ignore': 'the pose of the arms'}],
     'holds': [{'thing': 'two gatling cannons', 'carried_by': 'the ends of both forearms', 'touches': 'the round red collars', 'points': 'forward, away from his chest', 'in_front': 'nothing', 'behind': 'the forearm and its red pod'}],
     'look': [{'what': 'whole', 'picture': [0, 0, 1, 1], 'view': V + PHOTO % side, 'there': [0, 0, 1, 1]}], 'prompt': prompt}
    json.dump(t, open(R + 'art/checks/tickets/dread3d-%s.json' % side, 'w'), indent=1); return t
# ---- one wrong part at a time (fresh review of January 1, 7:07 PM: the cannon had 8 holes from the front, 6 in the side and three-quarter view)
KEEP = "Keep the FIRST picture exactly as it is: the same drawing of the same red war robot, same pose, same place and size, same outlines, same lines and colours, same light grey background. Change only this. "
MOUTH = "a grey steel ring, inside it a dark plate with EIGHT round holes in one full circle round a small cap in the middle, placed like the hours of a clock: one at the top, one at the bottom, one at the left and one at the right, these FOUR glow softly orange, and exactly between each two of them one DARK hole, four dark ones. Like on the FOURTH picture, his front view"
MEND = {
 'side-m': ('side', 'views/p1-side.jpg', 'side-right', "The round mouth at the right end of his grey gatling cannon shows too few holes. Paint this mouth anew, at the same place, same size and same narrow slanted oval as it is now: " + MOUTH + ". Because we look at it from the side, the circle of holes is squeezed to a narrow oval too, all eight can still be counted. And the small gem at the front edge of his helmet is BRIGHT green. Nothing else changes: one cannon, one horn in front of the other, two legs, no hand."),
 'quarter-m': ('quarter', 'views/p1-quarter.jpg', 'quarter-right', "The round mouth of the NEARER cannon, the one in front of his body at the left of the picture, shows too few holes and an orange smear. Paint this mouth anew, at the same place, same size and same oval as it is now: " + MOUTH + ". The mouth of the farther cannon at the right stays as it is. The barrels behind this mouth stay exactly as they are, with their orange rings and the glowing orange piece. The shoulder nearer to us stays exactly as it is, with all its red plates, also the pointed one behind it, and its two small orange lights. Nothing else changes: two cannons, two horns, two legs, no hand."),
 'front-m': ('front', 'phase1.jpg', 'front', "The small gem in the middle of his forehead is pale and grey. Paint this gem anew, same place, same size, same long six-sided shape with its dark setting: BRIGHT emerald green, clean and glassy, one light facet at the upper left. Nothing else changes: two cannons with eight holes each, two horns, two legs, no hand."),
 'back-m': ('back', 'views/p1-back.jpg', 'back', "He is brand new and has never been in a fight, but this picture shows damage: grey star-shaped chips of bare metal on both calves, a long scratch on the calf at the left, crossed scratches on both shoulder plates, chipped pale edges on elbows, forearms and hip plates. Take all of this away and continue the clean red plates there, with their panel lines, rivets and flat steps of colour. Every plate, every line of the armour, both hanging cannons and both round drums stay exactly where they are. Nothing else changes: two cannons, two horns, two legs, no hand.")}
def mend(name, tries=0):
    side, view, key, text = MEND[name]; prompt = KEEP + text + " No text."
    t = {'scene': 'reference sheet: dreadnought-phase1', 'purpose': 'reference', 'his_yes': 'January 1, pop-up: three sheets of the boss from photographs of the solid body, start', 'method': 'one part of the finished view painted anew, only the mouth, ' + name, 'tries': tries,
     'subjects': [{'who': 'dreadnought', 'state': 'phase1', 'side': key}],
     'refs': [{'file': B + V + ('views/p1-back.jpg' if side == 'back' else 'sheet3d/phase1-%s.jpg' % side), 'take': 'everything', 'ignore': 'the one part named in the order'}, {'file': B + V + 'sheet-phase1.jpg', 'take': 'how he looks', 'ignore': 'the poses, the writing, the boxes'}, {'file': B + V + view, 'take': 'nothing but his approved outline', 'ignore': 'the mouth of the cannon, it has too few holes'}, {'file': B + V + 'sheet3d/phase1-front.jpg', 'take': 'the mouth of the cannon: eight holes, four lit', 'ignore': 'the pose and the side'}],
     'holds': [{'thing': 'two gatling cannons', 'carried_by': 'the ends of both forearms', 'touches': 'the round red collars', 'points': 'forward, away from his chest', 'in_front': 'nothing', 'behind': 'the forearm and its red pod'}],
     'look': [{'what': 'whole', 'picture': [0, 0, 1, 1], 'view': V + ('views/p1-back.jpg' if side == 'back' else 'sheet3d/phase1-%s.jpg' % side), 'there': [0, 0, 1, 1]}], 'prompt': prompt}
    seen = []; t['refs'] = [r for r in t['refs'] if not (r['file'] in seen or seen.append(r['file']))] # no picture twice
    json.dump(t, open(R + 'art/checks/tickets/dread3d-%s.json' % name, 'w'), indent=1); return t
# ---- the sheet itself: finished views side by side on one ground line, details enlarged from the same views. Only laid out, nothing drawn, turned or mended.
def lay(out):
    import numpy as np
    from PIL import Image, ImageDraw
    W, H, G = 2720, 1530, (229, 232, 237); sheet = Image.new('RGB', (W, H), G); d = ImageDraw.Draw(sheet); D = R + V
    def load(f):
        im = Image.open(D + f).convert('RGB'); a = np.asarray(im).astype(float); g = np.median(np.concatenate([a[:12].reshape(-1, 3), a[-12:].reshape(-1, 3)]), 0)
        a = np.clip(a / g, 0, 1.15) * np.array(G); far = np.abs(a - np.array(G)).max(2); a[far < 9] = G; ys, xs = np.nonzero(far > 26); return Image.fromarray(a.clip(0, 255).astype('uint8')), (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)
    row = [('views/p1-side-left.jpg', 465), ('views/p1-quarter-left.jpg', 465), ('sheet3d/phase1-front.jpg', 465), ('sheet3d/phase1-quarter.jpg', 465), ('sheet3d/phase1-side.jpg', 465), ('views/p1-back.jpg', 465)]
    cut = []
    for f, high in row:
        im, b = load(f); b = (max(0, b[0] - 6), max(0, b[1] - 6), min(im.width, b[2] + 6), min(im.height, b[3] + 6)); k = high / (b[3] - b[1]); c = im.crop(b); cut.append(c.resize((round(c.width * k), high), Image.LANCZOS))
    gap = (W - 60 - sum(c.width for c in cut)) / (len(cut) - 1); assert gap > -4, gap; x = 30.0
    for c in cut: sheet.paste(c, (round(x), 560 - c.height)); x += c.width + gap
    # each detail fills its frame: file, middle and width of the cut (share of the picture)
    boxes = [('sheet3d/phase1-front.jpg', .50, .215, .46), ('sheet3d/phase1-front.jpg', .50, .395, .36), ('sheet3d/phase1-front.jpg', .185, .43, .36), ('sheet3d/phase1-side.jpg', .575, .405, .52),
             ('sheet3d/phase1-front.jpg', .265, .235, .34), ('sheet3d/phase1-front.jpg', .295, .665, .36), ('sheet3d/phase1-front.jpg', .285, .845, .34), ('views/p1-back.jpg', .50, .33, .50)]
    w, h = 655, 430
    for i, (f, cx, cy, wide) in enumerate(boxes):
        im, _ = load(f); cw = wide * im.width; ch = cw * h / w; x0, y0 = cx * im.width - cw / 2, cy * im.height - ch / 2
        c = Image.new('RGB', (round(cw), round(ch)), G); c.paste(im, (-round(x0), -round(y0))); px, py = 20 + (i % 4) * 675, 640 + (i // 4) * 445
        sheet.paste(c.resize((w, h), Image.LANCZOS), (px, py)); d.rectangle((px, py, px + w, py + h), outline=(70, 74, 84), width=3)
    sheet.save(out, quality=94); print('sheet', sheet.size, 'gap', round(gap))
if __name__ == '__main__':
    if sys.argv[1:2] == ['sheet']: lay(sys.argv[2])
    else:
        for s in (sys.argv[1:] or S): t = mend(s) if s in MEND else write(s); print('[dread3d-%s]' % s, t['prompt'] if len(sys.argv) == 2 else 'written')
