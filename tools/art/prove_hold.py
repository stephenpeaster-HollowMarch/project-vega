#!/usr/bin/env python3
"""Does the lock catch a badly held weapon? (Stephen, January 1: "What do you think I would have against this picture?") Plants the real mistake and its relatives
in a copy of art/checks, wants a refusal for the RIGHT reason each time, and a go for the honest order and the honest review."""
import copy, json, os, shutil, subprocess, sys, tempfile
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); T = tempfile.mkdtemp(); C = T + '/art/checks/'
os.makedirs(C + 'tickets'); [shutil.copy(R + '/art/checks/' + f, C) for f in ('passports.json', 'story.json', 'words.json')]
SHEET, VIEW, OLD = 'art/characters/vega/sheet.jpg', 'art/characters/vega/stance/neutral.jpg', 'art/characters/vega/run/right-08.jpg'
for f in (SHEET, VIEW, OLD, 'art/3d.jpg', 'new.jpg'): os.makedirs(os.path.dirname(T + '/' + f), exist_ok=True); open(T + '/' + f, 'w').write(f)
HOLD = {'weight': 'lies on her right shoulder, close to the neck', 'right_hand': 'round the pistol grip, finger at the trigger', 'left_hand': 'flat under the heavy barrel, far in front', 'points': 'where she faces', 'aim': {'at': 'up the road at the enemies', 'off': 2, 'in_motion': 'seen on the bridge'}, 'picture': 'art/3d.jpg', 'his_yes': 'January 1: yes, like this'}
REAL = json.load(open(R + '/art/checks/tickets/vega-run-right-07.json')); SETS = {'vega-run': {'files': r'art/characters/vega/run/right-\d+\.jpg$'}}
OK = copy.deepcopy(REAL); OK.update(set_name='vega-run', tries=0, refs=[dict(x, file=f) for x, f in zip(REAL['refs'], ('art/3d.jpg', SHEET, VIEW))]); OK['holds'][0]['acted_out'] = 'shoulder'
def run(*a):
    r = subprocess.run([sys.executable, R + '/tools/art/check.py', *a], capture_output=True, text=True, env=dict(os.environ, ART_ROOT=T)); return r.returncode, r.stdout + r.stderr
def put(n, d): json.dump(d, open(C + n, 'w'))
def looked(t, grade='same', **other):
    put('holds.json', {'shoulder': HOLD}); put('tickets/x.json', t)
    put('a.json', {r['file']: {'shoulder': {'grade': other.get(r['file'], grade), 'seen': 'right hand at the grip, left hand under the barrel'}} for r in t['refs']}); return run('refs', 'x', C + 'a.json')
def order(t, hold=HOLD, sets=SETS, look=True, **other):
    for f in ('seen.json', 'holds.json'): os.path.exists(C + f) and os.remove(C + f)
    put('sets.json', sets)
    if look: looked(t, **other)
    put('holds.json', {'shoulder': hold} if hold else {}); put('tickets/x.json', t); return run('ticket', 'x')
def with_(**k): return dict(copy.deepcopy(OK), **k)
def ref(f): t = copy.deepcopy(OK); t['refs'].append({'file': f, 'take': 'line', 'ignore': 'nothing'}); return t
def held(**k): t = copy.deepcopy(OK); t['holds'][0].update(k); return t
caught = lambda r, why: r[0] != 0 and why in r[1]
FAULT = {'vega-run': dict(SETS['vega-run'], fault='the grip is empty', check=[OLD], found={})}
tests = {'the real order of January 1': caught(order(REAL, look=False), 'ACT IT OUT FIRST'), 'a hold he never saw': caught(order(OK, dict(HOLD, his_yes='')), 'has not approved'),
  'a hold without the 3D figure': caught(order(OK, dict(HOLD, picture='art/none.jpg')), 'no picture of the 3D figure'), 'a hold that forgets the left hand': caught(order(OK, dict(HOLD, left_hand='')), 'left_hand'),
  'the line simply left empty': caught(order(with_(holds=[])), 'says nothing is held'), 'called "not held" although she carries it': caught(order(held(acted_out='not held')), 'so it is held'),
  'pictures attached that nobody compared': caught(order(OK, look=False), 'was not compared'), 'the old drawing with the empty grip as a model': caught(order(ref(OLD), **{OLD: 'different'}), 'SHOWS ANOTHER HOLD'),
  'a set with a known fault, not checked': caught(order(OK, sets=FAULT), 'not checked for it yet'), 'a drawing known to have the fault': caught(order(ref(OLD), sets={'vega-run': dict(FAULT['vega-run'], found={OLD: {'grade': 'bad', 'seen': 'the grip is empty here'}})}), 'has the fault itself'),
  'nobody measured where the cannon points': caught(order(OK, {k: v for k, v in HOLD.items() if k != 'aim'}), 'WHERE DOES IT POINT'), 'the cannon that points at the sea': caught(order(OK, dict(HOLD, aim=dict(HOLD['aim'], off=40))), 'degrees past the enemies'),
  'never seen in motion': caught(order(OK, dict(HOLD, aim=dict(HOLD['aim'], in_motion=''))), 'never seen in motion'),
  'no word about the set': caught(order(with_(set_name='')), 'no "set_name"')}
go = order(OK); tests['THE HONEST ORDER GOES THROUGH'] = go[0] == 0 and 'ready' in go[1]
# the approved view shows another hold: it is refused, its part without arms and weapon goes along, but only if a stranger really said so
CUT = 'art/cut.jpg'; open(T + '/' + CUT, 'w').write('cut'); part = copy.deepcopy(OK); part['refs'][2] = dict(part['refs'][2], file=CUT, crop_of=VIEW)
def with_cut(view_grade):
    order(OK, **{VIEW: view_grade}); seen = json.load(open(C + 'seen.json')); looked(part); now = json.load(open(C + 'seen.json')); now.update({k: v for k, v in seen.items() if v['file'] == VIEW}); put('seen.json', now); put('holds.json', {'shoulder': HOLD}); return run('ticket', 'x')
tests['the approved view with another hold'] = caught(order(OK, **{VIEW: 'different'}), 'SHOWS ANOTHER HOLD'); tests['a cut of the view although the view is fine'] = caught(with_cut('same'), 'is not among the refs')
r = with_cut('different'); tests['THE CUT WITHOUT ARMS GOES THROUGH'] = r[0] == 0 and 'ready' in r[1]; order(OK)
# a picture changed after it was compared has to be compared again
open(T + '/art/3d.jpg', 'w').write('changed'); tests['a model changed after the look'] = caught(run('ticket', 'x'), 'was not compared'); open(T + '/art/3d.jpg', 'w').write('art/3d.jpg')
# the review of the finished picture
n = len(json.load(open(C + 'passports.json'))['vega']['items']); fine = lambda s: {'grade': 'ok', 'seen': 'this is what I see, point ' + s}
ANSWER = {'part1': ['what my eyes say, number %d' % i for i in range(6)], 'holds': [fine('hold')], 'who': {'vega': [fine('v%d' % i) for i in range(n)]}, 'set': fine('set'), 'hands': {'shoulder': {k: fine(k) for k in ('weight', 'right_hand', 'left_hand', 'both_arms', 'aim')}}}
def review(a): order(OK); put('a.json', a); return run('pass', T + '/new.jpg', 'x', C + 'a.json')
empty = copy.deepcopy(ANSWER); empty['hands']['shoulder']['right_hand'] = {'grade': 'fatal', 'seen': 'the grip hangs in the air, no hand on it'}; silent = copy.deepcopy(ANSWER); del silent['hands']
tests['a reviewer who sees the empty grip'] = caught(review(empty), 'no hand on it'); tests['and the whole set is closed by that'] = json.load(open(C + 'sets.json'))['vega-run'].get('check') == [OLD] and caught(run('ticket', 'x'), 'not checked for it yet')
side = copy.deepcopy(ANSWER); side['hands']['shoulder']['aim'] = {'grade': 'visible', 'seen': 'the barrel points at the sea, the shots fly up the road'}; tests['a reviewer who sees it point sideways'] = caught(review(side), 'points at the sea'); put('sets.json', SETS)
tests['a review that says nothing about the hands'] = caught(review(silent), 'not really answered'); r = review(ANSWER); tests['THE HONEST REVIEW GOES THROUGH'] = r[0] == 0 and 'stamped' in r[1]
# the video
os.makedirs(C + 'causes'); put('causes/v.json', {k: 'a full and honest sentence about this fault' for k in ('saw', 'real', 'why', 'objects', 'plan')}); open(T + '/v.mp4', 'w').write('v')
V = {'art': 'nothing new drawn', 'pictures': 9, 'limbs': 'x' * 20, 'edges': 'x' * 20, 'motion': 'x' * 20, 'covered': 'x' * 20, 'strange': ['a', 'b', 'c'], 'faults': [], 'solves': {'grade': 'solves', 'why': 'the cause is gone, as far as I see'}}
def film(v): put('a.json', v); return run('game', T + '/v.mp4', 'proof', C + 'a.json')
tests['a video nobody checked for the hands'] = caught(film(V), 'who holds what'); r = film(dict(V, holds={'grade': 'ok', 'seen': 'right hand at the grip, left under the barrel'})); tests['THE HONEST VIDEO GOES THROUGH'] = r[0] == 0
shutil.rmtree(T); missed = [k for k, v in tests.items() if not v]
sys.exit('THE LOCK FAILS: ' + '; '.join(missed)) if missed else print('the lock passes all %d: every planted mistake refused for the right reason, the honest ones go through' % len(tests))
