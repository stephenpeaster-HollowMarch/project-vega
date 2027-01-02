#!/usr/bin/env python3
"""Does the lock catch a lazy solution? Plants the real ones of December and January and wants a refusal for each, and a go for the honest one."""
import json, os, subprocess, sys
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); D = R + '/art/checks/causes/'; GOOD = {'saw': 'The flamethrower moves badly through objects.', 'real': 'Fire hits the thing, breaks on it and washes over it on all sides.', 'why': 'In jet.gd the flame always aims at the raiders, never at the power-up she shoots at.', 'objects': 'That the power-up does not answer. It glows, keeps soot and burns on.', 'plan': 'The fire hits the power-up, washes over it and leaves glow and soot on it.'}
def ask(c):
    f = D + 'proof-only.json'
    if c is not None: json.dump(c, open(f, 'w'))
    r = subprocess.run([sys.executable, R + '/tools/art/check.py', 'cause', 'proof-only'], capture_output=True, text=True)
    if os.path.exists(f): os.remove(f)
    return r.returncode == 0
bad = {'nothing written down': None, 'no cause looked up': dict(GOOD, why=''), 'no objection named': dict(GOOD, objects='none'),
       'the jet that swerves': dict(GOOD, plan='The jet swerves round the power-up so it is never cut off.'), 'dust over the missing leg': dict(GOOD, plan='Dust covers the place where the leg is missing.'),
       'the fall played backwards': dict(GOOD, plan='She gets up with her fall played backwards, it is there already.'), 'see-through soldiers': dict(GOOD, plan='The soldiers become see-through in front of the canister.')}
missed = [k for k, c in bad.items() if ask(c)]
if missed or not ask(GOOD) or not ask(dict(bad['see-through soldiers'], his_yes='January 1: yes, for this one case')): sys.exit('THE LOCK FAILS: %s' % (missed or 'it refuses an honest plan'))
print('the lock catches all %d lazy ones and lets the honest plan through' % len(bad))
