#!/usr/bin/env python3
"""Replaces tools/art/check.py. The stamp a picture or film needs before Stephen sees it.
  check.py ticket <id>                 is this ticket ready to be paid for?
  check.py crops  <file> <id> <out>    one picture: each risky place enlarged, beside the approved view
  check.py brief  <file> <id>          the text for the fresh reviewer
  check.py pass   <file> <id> <answer.json>
  check.py frames <video> <folder> [from to every x y w h]   every picture of an animation, enlarged, on sheets of six
  check.py gamebrief <file> <folder>   the text for the fresh reviewer of a picture or video of the running game
  check.py game   <file> <why> <answer.json>   pictures and videos of the running game: only with the reviewer's answer
  check.py his    <file>               only for a file of the package Stephen gave (art/guide), unchanged
  check.py modelbrief <file> <hold>    the reviewer's text for a plain photograph of the 3D model, then
  check.py model  <file> <answer.json>"""
import hashlib, json, os, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import guard
ROOT, at, load = guard.ROOT, guard.at, guard.load
GRADES = ('ok', 'hidden', 'small', 'visible', 'fatal')
ASK = ['COUNT. Heads, arms, legs, hands, horns, cannons, swords, shields. Write the numbers.',
       'CARRY. For each thing held or worn: which body part carries it? Follow that limb with your finger from the shoulder outward and name every part you cross.',
       'TOUCH. What exactly touches the thing, and where on it? If you cannot see a contact, write "no contact seen".',
       'POINT. Which way does each weapon point: up, down, left of the picture, right of the picture, at us, away from us?',
       'LAYERS. Name what lies directly in front of each held thing, and what is directly behind its middle.',
       'STRANGE. Name the three strangest things in this picture. There are always three.']
def tick(i): return load('tickets', i + '.json')
def names(t): return ['%s-%s' % (s['who'], s['state']) if s.get('state') else s['who'] for s in t['subjects']]
def stamp(f, e):
    b = load('stamps.json') if os.path.exists(at('stamps.json')) else {}
    b[hashlib.sha256(open(f, 'rb').read()).hexdigest()] = dict(e, file=os.path.basename(f), at=time.strftime('%Y-%m-%d %H:%M')); json.dump(b, open(at('stamps.json'), 'w'), indent=1); print('stamped', os.path.basename(f))
def main(a):
    if a[0] == 'frames':
        import cv2, numpy as np
        os.makedirs(a[2], exist_ok=True); v = cv2.VideoCapture(a[1]); n = [int(x) for x in a[3:]] + [0, 10 ** 9, 1, 0, 0, 0, 0][len(a) - 3:]; k = 0; row = []; page = 0
        def out():
            nonlocal row, page
            if row: cv2.imwrite(os.path.join(a[2], 'sheet_%02d.jpg' % page), np.vstack([np.hstack((row + [np.zeros_like(row[0])] * 6)[i:i + 3]) for i in (0, 3)]), [1, 92]); page += 1; row = []
        while True:
            ok, f = v.read()
            if not ok or k > n[1]: break
            if k >= n[0] and (k - n[0]) % n[2] == 0:
                f = f[n[4]:n[4] + n[6], n[3]:n[3] + n[5]] if n[5] else f; s = 640 / f.shape[1]; f = cv2.resize(f, None, fx=s, fy=s, interpolation=cv2.INTER_CUBIC); cv2.putText(f, str(k), (8, 34), 0, 1.1, (0, 255, 255), 3); row.append(f)
                if len(row) == 6: out()
            k += 1
        out(); return print(page, 'sheets')
    if a[0] == 'gamebrief':
        return print('''You check a new animation or picture of a game that you did not make. Its maker already missed a robot with no lower leg while it stood up. Assume there is another fault like that and hunt for it. Players will see it at once.
The file: %s. Open EVERY sheet in %s (each picture carries its number). Look at each single picture, not at the sheet as a whole.
For every picture: count arms, legs, FEET, hands, horns, weapons of each figure that is new. Follow each limb from the body to its end. Follow the outline all the way round: cut lines, straight edges where nothing is straight, holes, halos, doubled parts, parts that float, bits of an old background, parts that change size or sharpness from one picture to the next. Does anything jump, slide or pop between two pictures? Does dust, smoke or light sit exactly where something could be missing? Say so.
Answer only with JSON:
{"pictures": how many you opened, "limbs": "what you counted, with picture numbers", "edges": "what the outlines look like, with numbers", "motion": "jumps, slides, pops, with numbers", "covered": "what is hidden behind effects, with numbers", "strange": ["the three strangest things, always three"], "faults": [{"pictures": "12 to 18", "what": "", "grade": "fatal, visible or small"}]}''' % (a[1], a[2]))
    if a[0] == 'game':
        if len(a) < 4 or not a[-1].endswith('.json'): sys.exit('refused: check.py game <file> "<which build, which moment>" <answer.json of the fresh reviewer>. See frames and gamebrief.')
        r = json.load(open(a[-1])); art = str(r.get('art', ''))
        if not (art.startswith(('nothing new drawn', 'generated:')) or art.startswith('cut and paste, his yes:') and len(art) > 40): sys.exit('refused: add "art" to the answer: "nothing new drawn", "generated: by which model or by whom", or "cut and paste, his yes: his own words"')
        if not isinstance(r.get('pictures'), int) or r['pictures'] < 1 or min(len(str(r.get(k, ''))) for k in ('limbs', 'edges', 'motion', 'covered')) < 15 or len(r.get('strange') or []) != 3: sys.exit('refused: the review is not answered')
        bad = [f for f in r.get('faults') or [] if f.get('grade') != 'small']
        if bad: sys.exit('refused, mend it or tell him first:\n ' + '\n '.join('%s %s: %s' % (f.get('grade'), f.get('pictures'), f.get('what')) for f in bad))
        small = ['%s: %s' % (f.get('pictures'), f.get('what')) for f in r.get('faults') or []]; stamp(a[1], {'game': ' '.join(a[2:-1]), 'art': art, 'small': small})
        return print('TELL HIM these small faults:\n ' + '\n '.join(small) if small else 'no small faults')
    if a[0] == 'his':
        mine, folder = open(a[1], 'rb').read(), os.path.join(ROOT, 'art/guide')
        for d in ('evidence', 'guides'):
            for f in os.listdir(os.path.join(folder, d)):
                if open(os.path.join(folder, d, f), 'rb').read() == mine: return stamp(a[1], {'his': d + '/' + f})
        sys.exit('refused: not one of his files, or changed')
    if a[0] == 'modelbrief':
        print('You check plain photographs of a rough 3D model that you did not make. Facets and flat colours are fine. Assume the way things are HELD is wrong and hunt for it.\nOpen only %s. First answer from your eyes alone, for each robot in it:' % a[1])
        for i, x in enumerate(ASK, 1): print(' %d. %s' % (i, x))
        print('\nThen: it must show this. ' + ' '.join(a[2:]))
        return print('\nAnswer only with JSON: {"part1": [six texts], "hold": {"grade": "ok, small, visible or fatal", "seen": ""}}')
    if a[0] == 'model':
        r = json.load(open(a[2])); h = r.get('hold') or {}
        if len(r.get('part1') or []) != len(ASK) or min(len(str(x)) for x in r['part1']) < 15: sys.exit('refused: part 1 is not answered')
        if h.get('grade') not in ('ok', 'small') or len(str(h.get('seen', ''))) < 15: sys.exit('refused: %s' % h)
        return stamp(a[1], {'model': h})
    t = tick(a[1] if a[0] == 'ticket' else a[2]); book = load('passports.json')
    if a[0] == 'ticket':
        bad = guard.ticket_faults(t); print('\n'.join(['NOT READY'] + bad) if bad else 'ready'); sys.exit(bool(bad))
    if a[0] == 'crops':
        from PIL import Image, ImageDraw
        pic = Image.open(a[1]).convert('RGB'); rows = []
        def cut(im, b): x = im.crop((int(b[0] * im.width), int(b[1] * im.height), int(b[2] * im.width), int(b[3] * im.height))); s = min(900 / x.width, 900 / x.height); return x.resize((int(x.width * s), int(x.height * s)), 1)
        for r in t['look']: rows.append((r['what'], cut(pic, r['picture']), cut(Image.open(os.path.join(ROOT, r['view'])).convert('RGB'), r['there'])))
        out = Image.new('RGB', (1840, 950 * len(rows)), 'white'); d = ImageDraw.Draw(out)
        for i, (n, p, q) in enumerate(rows): d.text((10, 950 * i + 8), n + ':   LEFT the new picture, RIGHT the approved view', fill='black', font_size=26); out.paste(p, (10, 950 * i + 45)); out.paste(q, (930, 950 * i + 45))
        return out.save(a[3], quality=92)
    if a[0] == 'brief':
        print('You check a picture you did not make. Assume it has a fault and hunt for it. A wrong "ok" costs real money, a wrong alarm costs seven cents.\nOpen only %s and its enlarged crops.\n\nPART 1. Before you read on, look at the picture and answer from your eyes alone:' % a[1])
        for i, x in enumerate(ASK, 1): print(' %d. %s' % (i, x))
        print('\nPART 2. This is what it must show. The moment: %s.' % t['scene'])
        for h in t['holds']: print(' HOLD: the %(thing)s is carried by %(carried_by)s, touched by %(touches)s, points %(points)s. In front of it: %(in_front)s. Behind its middle: %(behind)s.' % h)
        for n in names(t):
            print(' %s:' % n)
            for i, x in enumerate(book[n]['items'], 1): print('  %d. %s' % (i, x))
        print(' OTHER PICTURES OF THIS SET, it must agree with each: %s' % (', '.join(t.get('set') or []) or 'none'))
        print('\nGrade each point: fatal = wrong thing, wrong limb, wrong count of limbs or weapons, wrong hold, wrong state. visible = seen at phone size. small = only seen enlarged. hidden = covered or out of the picture. ok.\nAnswer only with JSON: {"part1": [six texts], "holds": [{"grade": "", "seen": ""} for each HOLD], "who": {"<name>": [{"grade": "", "seen": ""} for each point]}, "set": {"grade": "", "seen": ""}}')
    if a[0] == 'pass':
        r = json.load(open(a[3])); faults = []; small = []; seen = []
        if len(r.get('part1') or []) != len(ASK) or min(len(str(x)) for x in r['part1']) < 15: sys.exit('refused: part 1 is not answered')
        if sorted(r.get('who') or {}) != sorted(names(t)): sys.exit('refused: the review is about %s, the ticket about %s' % (sorted(r.get('who') or {}), sorted(names(t))))
        todo = [('holds', r.get('holds') or [], len(t['holds']))] + [(n, r['who'][n], len(book[n]['items'])) for n in names(t)] + [('set', [r.get('set') or {}], 1)]
        for n, pts, want in todo:
            if len(pts) != want: sys.exit('refused: %s has %d points, the review %d' % (n, want, len(pts)))
            for i, p in enumerate(pts, 1):
                g, s = p.get('grade'), str(p.get('seen', '')); seen.append(s)
                if g not in GRADES or len(s) < 15: faults.append('%s %d: not really answered' % (n, i))
                elif g in ('fatal', 'visible'): faults.append('%s %d, %s: %s' % (n, i, g, s))
                elif g == 'small': small.append('%s %d: %s' % (n, i, s))
        if len(set(seen)) < len(seen): faults.append('the same sentence was given for several points')
        if faults: sys.exit('refused:\n ' + '\n '.join(faults))
        stamp(a[1], {'ticket': a[2], 'small': small}); print('TELL HIM these small faults:\n ' + '\n '.join(small) if small else 'no small faults')
if __name__ == '__main__': main(sys.argv[1:]) if len(sys.argv) > 2 else sys.exit(__doc__)
