#!/usr/bin/env python3
"""Replaces tools/art/check.py. The stamp a picture or film needs before Stephen sees it.
  check.py ticket <id>                 is this ticket ready to be paid for?
  check.py crops  <file> <id> <out>    one picture: each risky place enlarged, beside the approved view
  check.py brief  <file> <id>          the text for the fresh reviewer
  check.py pass   <file> <id> <answer.json>
  check.py game   <file> <why>         only for pictures taken from the running game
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
    if a[0] == 'game': return stamp(a[1], {'game': ' '.join(a[2:]) or sys.exit('say which build and which moment')})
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
