#!/usr/bin/env python3
"""The stamp every picture and film needs before Stephen sees it (docs/art-check.md).
tools/art/guard.py refuses to send one without it.
  check.py brief <file> <who> [<who> ...]    the text for the fresh reviewer
  check.py pass <file> <review.json>         stamps it, if every single point passed
  check.py free <file> <why>                 no character art in it, or only what the running game shows
<who> is a name in art/checks/passports.json. The review: {"who": {"<name>": [{"ok": true, "seen": "what is really there"}, ...]}, "common": [...]}"""
import hashlib, json, os, sys, time
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
BOOK, PASS = os.path.join(ROOT, 'art/checks/stamps.json'), json.load(open(os.path.join(ROOT, 'art/checks/passports.json')))
COMMON = ['Count the limbs: right number of arms, legs, hands, horns, none from nowhere, none missing.',
          'Everything held or worn is really fastened: say WHICH body part carries it and what touches it. Nothing floats, nothing sits on the tip of something else.',
          'Weapons are held as a real fighter would hold them and point where the holder faces.',
          'Left and right are not swapped against the sheet.',
          'This is how the character looks in THIS part of the fight (shield on or off, damage, weapon).',
          'It agrees with the other pictures of the same set.']
sha = lambda f: hashlib.sha256(open(f, 'rb').read()).hexdigest()
def stamp(f, entry):
    book = json.load(open(BOOK)) if os.path.exists(BOOK) else {}
    book[sha(f)] = dict(entry, file=os.path.basename(f), at=time.strftime('%Y-%m-%d %H:%M')); json.dump(book, open(BOOK, 'w'), indent=1); print('stamped', os.path.basename(f))
if __name__ == '__main__':
    what, f, rest = sys.argv[1], sys.argv[2], sys.argv[3:]
    if what == 'brief':
        print('You are a strict art checker. You did not make this picture and gain nothing if it passes. Find the fault.\nLook at the picture %s with the Read tool, then at each sheet, then enlarge (crop) every arm, hand, weapon and shield and look again. For a film look at pictures taken from every half second of it.' % f)
        for who in rest:
            print('\nCHARACTER %s, sheet %s' % (who, os.path.join(ROOT, PASS[who]['sheet'])))
            for i, x in enumerate(PASS[who]['items'], 1): print(' %d. %s' % (i, x))
        print('\nCOMMON'); [print(' %d. %s' % (i, x)) for i, x in enumerate(COMMON, 1)]
        print('\nFor every point write first what you SEE, then whether it agrees. Not visible in the picture is ok, say so. In doubt it is a fault. Answer only with JSON: {"who": {"<name>": [{"ok": true or false, "seen": "..."}, one for each point]}, "common": [one for each point]}')
    elif what == 'pass':
        r = json.load(open(rest[0])); faults = []
        if not r.get('who'): sys.exit('refused: no character named')
        for who, points in r['who'].items():
            if len(points) != len(PASS[who]['items']): sys.exit('refused: %s has %d points, the review %d' % (who, len(PASS[who]['items']), len(points)))
            faults += ['%s %d: %s' % (who, i + 1, p.get('seen')) for i, p in enumerate(points) if p.get('ok') is not True or len(str(p.get('seen', ''))) < 8]
        if len(r.get('common', [])) != len(COMMON): sys.exit('refused: the common points are not complete')
        faults += ['common %d: %s' % (i + 1, p.get('seen')) for i, p in enumerate(r['common']) if p.get('ok') is not True or len(str(p.get('seen', ''))) < 8]
        if faults: sys.exit('refused:\n ' + '\n '.join(faults))
        stamp(f, {'who': list(r['who']), 'review': r})
    elif what == 'free': stamp(f, {'free': ' '.join(rest) or sys.exit('say why')})
