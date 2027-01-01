#!/usr/bin/env python3
"""The check of docs/kling-prompts.md for every film prompt. Without its stamp guard.py does not let a prompt out.
 look <prompt.txt>                      the machine check
 brief <prompt.txt> <picture> ...       prints what the stranger gets, in the order @Image1, @Image2 ...
 pass <prompt.txt> <review.json>        machine check + review, then the stamp"""
import hashlib, json, os, re, sys, time
ROOT = os.environ.get('ART_ROOT') or os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
# The structure Stephen asked for on December 31, with what Kling 4.5 needs inside it.
BLOCKS = ['Video Concept', 'Character', 'Background and Lighting', 'Camera Work and Animation', 'Must Stay the Same', 'Music and Sound', 'Prohibited']
BEAT = r'^\((\d+(?:\.\d+)?)\s*[-\u2013]\s*(\d+(?:\.\d+)?) seconds\) *(.*)$'
def parts(t):
    at = [(m.start(), b) for b in BLOCKS for m in [re.search(r'^\(%s\)' % b, t, re.M)] if m]
    m = re.search(BEAT, t, re.M)
    if m: at.append((m.start(), 'Beats'))
    at.sort(); p = {b: t[s:(at[i + 1][0] if i + 1 < len(at) else len(t))] for i, (s, b) in enumerate(at)}
    p['Opening'] = t[:at[0][0]] if at else t
    return p, [b for _, b in at]
def beats(p): return [(float(a), float(b), x) for a, b, x in re.findall(BEAT, p.get('Beats', ''), re.M)]
def faults(t):
    p, order = parts(t); want = BLOCKS[:4] + ['Beats'] + BLOCKS[4:]; bad = ['part missing: (%s)' % b for b in want if b not in p]
    if order != [b for b in want if b in p]: bad.append('parts in the wrong order: ' + ', '.join(order))
    o = p['Opening']; m = re.match(r'\s*(\d+) seconds, (?:vertical 9:16%s)' % ('|square 1:1|horizontal 4:3|horizontal 16:9|vertical 3:4' if 'cut out for a game' in t else ''), o); long = int(m[1]) if m else 0
    if not 3 <= long <= 45: bad.append('the first words must be the length and shape: "5 seconds, vertical 9:16"')
    # A move in the game with its exact first and last picture goes without the sheet (Stephen, December 31, 10:14 PM: "Yes, exact pictures").
    exact = 'cut out for a game' in t and '@Image1 is the exact opening picture' in o and '@Image2 is the exact closing picture' in o and '@Image3' not in t
    for w in ('Strictly preserve', 'Full-screen footage') + (() if exact else ('only a label', 'character reference sheet')):
        if w not in o: bad.append('opening: "%s" is missing' % w)
    c = p.get('Camera Work and Animation', '')
    if not re.search(r'continuous shot|cut', c): bad.append('camera: one continuous shot, or where are the cuts?')
    b = beats(p)
    if len(b) < 2: bad.append('no beats like "(0-1.2 seconds) ..."')
    else:
        if b[0][0] != 0: bad.append('the beats do not start at 0')
        bad += ['beats: gap or overlap at %s seconds' % b[i][0] for i in range(1, len(b)) if abs(b[i][0] - b[i - 1][1]) > .001]
        if abs(b[-1][1] - long) > .001: bad.append('the beats end at %s seconds, the first line says %s' % (b[-1][1], long))
        bad += ['beat %s-%s is longer than 3 seconds' % (x, y) for x, y, _ in b if y - x > 3]
        bad += ['beat %s-%s does not say what the camera does' % (x, y) for x, y, z in b if 'camera' not in z.lower()]
        if not re.search(r'ends|closing', b[-1][2], re.I): bad.append('the last beat does not name the closing picture')
    s = p.get('Music and Sound', ''); bad += ['sound: "%s" missing' % w for w in ('Sound effects:', 'Music:', 'Voices:') if w not in s]
    a = p.get('Prohibited', '').lower(); bad += ['prohibited: "%s" missing' % w for w in ('subtitles', 'text', 'logos', 'watermarks') if w not in a]
    asked = (p.get('Beats', '') + s.split('Music:')[0] + c).lower()
    for w in [x.strip(' .\n') for x in re.split(r'[,.]', a.replace('(prohibited)', ''))]:
        if w and w not in ('cuts', 'text', 'hands', 'numbers') and re.search(r'\b%s\b' % re.escape(w), asked): bad.append('prohibited is "%s", but the prompt asks for it' % w)
    used = sorted({int(n) for n in re.findall(r'@Image(\d+)', t)})
    if used != list(range(1, len(used) + 1)) or not used: bad.append('the pictures are not numbered 1, 2, 3')
    bad += ['@Image%d has no job in the opening' % n for n in used if not re.search(r'@Image%d (is|shows|defines)' % n, o)]
    if 'heavy steps' in asked: bad.append('"heavy steps" gives a slow walk')
    k = p.get('Must Stay the Same', '').lower()
    if 'every' not in k and 'always' not in k: bad.append('nothing is named that must stay the same')
    return bad
def main(a):
    t = open(a[1]).read(); bad = faults(t)
    if a[0] == 'look': print('\n'.join(bad) or 'no fault found by the machine'); return bool(bad)
    if a[0] == 'brief':
        n = len(beats(parts(t)[0]))
        print('You are a film director who shoots exactly what a text says. You did not write it. Assume it has at least one mistake: a wrong yes costs a whole film.\n1. Open every picture, at full size:\n' + '\n'.join('@Image%d = %s' % (i, os.path.abspath(f)) for i, f in enumerate(a[2:], 1)))
        print('2. Read the prompt: ' + os.path.abspath(a[1]) + '\n3. Look for: sentences that contradict each other. Sentences that contradict what a picture really shows (camera height, left and right, what is cut off, how many, how large). Things the text needs that no picture shows. Things that cannot happen in the seconds given. Things left open that a video model would invent. For action: anything that would come out slow or dull.')
        print('Grades: fatal = the film will be wrong. visible = a viewer will notice. small = hardly matters.\nAnswer only with JSON: {"pictures": [one sentence for each picture: camera height, what is seen, what is cut off], "beats": [%d sentences, one for each beat: what you would shoot], "faults": [{"grade": "", "quote": "", "why": "", "instead": ""}]}. "faults" may be empty only if you really found nothing.' % n); return 0
    if a[0] == 'pass':
        v = json.load(open(a[2])); used = len({n for n in re.findall(r'@Image(\d+)', t)}); say = v.get('pictures', []) + v.get('beats', [])
        if len(v.get('pictures', [])) != used: bad.append('review: %d pictures described, the prompt has %d' % (len(v.get('pictures', [])), used))
        if len(v.get('beats', [])) != len(beats(parts(t)[0])): bad.append('review: not one sentence for each beat')
        if any(len(str(x)) < 25 for x in say) or len(set(map(str, say))) != len(say): bad.append('review: empty or repeated answers')
        if 'faults' not in v: bad.append('review: no "faults"')
        for x in v.get('faults', []):
            if x.get('grade') != 'small': bad.append('%s: "%s" %s Instead: %s' % (x.get('grade', 'ungraded'), x.get('quote'), x.get('why'), x.get('instead')))
        if bad: print('refused:\n ' + '\n '.join(bad)); return 1
        f = os.path.join(ROOT, 'art/checks/stamps.json'); book = json.load(open(f)) if os.path.exists(f) else {}
        book[hashlib.sha256(open(a[1], 'rb').read()).hexdigest()] = {'prompt': True, 'file': os.path.basename(a[1]), 'at': time.strftime('%Y-%m-%d %H:%M')}; json.dump(book, open(f, 'w'), indent=1); print('stamped', os.path.basename(a[1])); return 0
    raise SystemExit(__doc__)
if __name__ == '__main__': sys.exit(int(main(sys.argv[1:]))) if len(sys.argv) > 2 else sys.exit(__doc__)
