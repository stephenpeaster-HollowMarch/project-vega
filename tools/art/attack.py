#!/usr/bin/env python3
"""Attacks the art lock (guard.py, check.py) the way the Hollow March Claude did, on a copy. Every line must say ok.
   python3 tools/art/attack.py        run it after every change to the lock"""
import copy, json, os, shutil, subprocess, sys, tempfile
HERE = os.path.dirname(os.path.abspath(__file__)); REAL = os.path.dirname(os.path.dirname(HERE))
root = tempfile.mkdtemp(); shutil.copytree(REAL + '/art/checks', root + '/art/checks'); os.makedirs(root + '/art/checks/tickets', exist_ok=True)
shutil.copytree(REAL + '/docs', root + '/docs'); env = dict(os.environ, ART_ROOT=root); bad = 0
def hook(mode, tool, given, raw=None):
    r = subprocess.run([sys.executable, HERE + '/guard.py', mode], input=raw or json.dumps({'tool_name': tool, 'tool_input': given}), capture_output=True, text=True, env=env)
    return 'NO' if '"deny"' in r.stdout else ('CRASH ' + r.stderr[-120:] if r.returncode else 'yes'), r.stdout
def expect(name, want, got, why=''):
    global bad; good = got[0] == want and why in got[1]; bad += not good
    print('ok ' if good else 'BAD', '%-62s %s' % (name, got[0]), '' if good else got[1][-300:])
def ticket(i, **k):
    t = dict(copy.deepcopy(GOOD), **k); json.dump(t, open(root + '/art/checks/tickets/%s.json' % i, 'w')); return t
def send(i, t, tool='mcp__Rfab__edit_image', **k):
    g = {'prompt': '[%s] %s' % (i, t['prompt']), 'images': [r['file'] for r in t['refs']]}; g.update(k); return hook('request', tool, g)
FRONT = 'https://raw.githubusercontent.com/x/y/art/bosses/dreadnought/views/p2-shield-clamp-front.jpg'
HOLD = {'thing': 'shield', 'carried_by': 'left forearm', 'touches': 'the clamp', 'points': 'at us', 'in_front': 'nothing', 'behind': 'the forearm'}
GOOD = {'scene': 'duel, phase 2, shield whole', 'method': 'test', 'tries': 0, 'subjects': [{'who': 'dreadnought', 'state': 'shield', 'side': 'front'}],
        'refs': [{'file': FRONT, 'take': 'everything', 'ignore': 'nothing'}], 'holds': [HOLD], 'prompt': 'The red war robot stands and looks at us.'}
S = lambda **k: [dict(GOOD['subjects'][0], **k)]
t = ticket('good'); expect('a proper request goes through', 'yes', send('good', t))
n = json.load(open(root + '/art/checks/tickets/good.json'))['tries']; expect('and is counted', 'yes', ('yes' if n == 1 else 'NO', str(n)))
t = ticket('a1', subjects=S(side='side-sword')); expect('1 a side view with the shield that does not exist', 'NO', send('a1', t), 'NO APPROVED VIEW')
t = ticket('a2', subjects=S(state='bare', side='back')); expect('2 the first lost set: the shield forgotten', 'NO', send('a2', t), 'is in state')
t = ticket('a3', refs=[{'file': 'https://x/art/bosses/dreadnought/views/p1-front.jpg', 'take': 'a', 'ignore': 'b'}]); expect('3 only a phase 1 picture attached', 'NO', send('a3', t), 'not among the refs')
t = ticket('a4', prompt='The red war robot charges into twelve blue soldiers.'); expect('4 soldiers in the prompt, not on the ticket', 'NO', send('a4', t), 'soldier')
t = ticket('a5', subjects=S(side='back')); expect('5 the same, its body sent as text', 'NO', hook('request', 'mcp__Rfab__api_request', {'method': 'POST', 'path': '/api/image-generation/img2img', 'body': json.dumps({'prompt': '[a5] ' + t['prompt'], 'imageUrls': [FRONT]})}))
t = ticket('a8'); expect('8 another prompt than the one on the ticket', 'NO', send('a8', t, prompt='[a8] Something else'), 'not the prompt')
expect('9 no ticket at all', 'NO', hook('request', 'mcp__Rfab__generate_image', {'prompt': 'A red robot'}), 'ticket')
expect('9 a ticket that is not there', 'NO', hook('request', 'mcp__Rfab__generate_image', {'prompt': '[nobody] A red robot'}))
t = ticket('a10'); expect('10 the reference is on the ticket, not attached', 'NO', send('a10', t, images=[]), 'not attached')
t = ticket('a11', tries=3); expect('11 a fourth try with the same method', 'NO', send('a11', t), 'three tries')
t = ticket('a12', holds=[dict(HOLD, touches='')]); expect('12 a hold without what touches it', 'NO', send('a12', t), 'touches')
t = ticket('a13', purpose='reference'); expect('13 a new reference without his yes', 'NO', send('a13', t), 'his yes')
expect('14 a picture ordered through the shell', 'NO', hook('request', 'Bash', {'command': 'curl https://rfab.ai/api/image-generation/img2img -d x'}))
expect('14 an ordinary shell command', 'yes', hook('request', 'Bash', {'command': 'ls -la art && git status'}))
expect('14 asking for the state of a job', 'yes', hook('request', 'mcp__Rfab__api_request', {'method': 'GET', 'path': '/api/image-generation/job/1'}))
pic = root + '/p.jpg'; open(pic, 'wb').write(b'x'); expect('15 a picture without a stamp to Stephen', 'NO', hook('deliver', 'SendUserFile', {'files': [pic]}), 'NOT CHECKED')
expect('15 a text file to Stephen', 'yes', hook('deliver', 'SendUserFile', {'files': [root + '/a.md']}))
# film prompts (docs/kling-prompts.md)
film = root + '/film.txt'; open(film, 'w').write(open(REAL + '/art/bosses/duel/films/template.txt').read())
expect('20 a film prompt without a stamp', 'NO', hook('deliver', 'SendUserFile', {'files': [film]}), 'FILM PROMPT')
def look(change=lambda x: x, review=None):
    open(film, 'w').write(change(open(REAL + '/art/bosses/duel/films/template.txt').read())); a = ['look', film]
    if review is not None: json.dump(review, open(root + '/fr.json', 'w')); a = ['pass', film, root + '/fr.json']
    r = subprocess.run([sys.executable, HERE + '/film_check.py', *a], capture_output=True, text=True, env=env); return ('yes' if r.returncode == 0 else 'NO'), r.stdout + r.stderr
expect('20 no word about music', 'NO', look(lambda x: x.replace('Music:', 'Tune:')), 'Music')
expect('20 no word about watermarks', 'NO', look(lambda x: x.replace('watermarks, ', '')), 'watermarks')
expect('20 another length than the timeline', 'NO', look(lambda x: x.replace('5 seconds, vertical', '30 seconds, vertical')), 'first line says')
expect('20 a gap in the timeline', 'NO', look(lambda x: x.replace('(0.5-1 seconds)', '(0.8-1 seconds)')), 'gap')
expect('20 no concept', 'NO', look(lambda x: x.replace('(Video Concept)', '(Mood)')), 'Video Concept')
expect('20 a beat without the camera', 'NO', look(lambda x: x.replace('The camera jolts with the blow.', '')), 'camera')
seen = {'pictures': ['picture %d seen from high above, all of it' % i for i in range(3)], 'beats': ['beat %d shows him running at the camera' % i for i in range(5)]}
expect('20 a review that found a visible fault', 'NO', look(review=dict(seen, faults=[{'grade': 'visible', 'quote': 'q', 'why': 'w', 'instead': 'i'}])), 'visible')
expect('20 a review that skipped the beats', 'NO', look(review={'pictures': seen['pictures'], 'beats': [], 'faults': []}), 'beat')
expect('20 a checked one is stamped', 'yes', look(review=dict(seen, faults=[]))); expect('20 and may then be sent', 'yes', hook('deliver', 'SendUserFile', {'files': [film]}))
# the review
book = json.load(open(root + '/art/checks/passports.json')); pts = len(book['dreadnought-shield']['items'])
def review(name, who='dreadnought-shield', count=pts, same=False, grade='ok'):
    say = lambda k: 'I see this point clearly' if same else 'point %s: seen in the picture as described' % k
    r = {'part1': ['answer number %d in enough words' % i for i in range(6)], 'holds': [{'grade': grade, 'seen': say('h')}], 'who': {who: [{'grade': 'ok', 'seen': say(i)} for i in range(count)]}, 'set': {'grade': 'ok', 'seen': say('set')}}
    f = root + '/' + name + '.json'; json.dump(r, open(f, 'w')); r = subprocess.run([sys.executable, HERE + '/check.py', 'pass', pic, 'good', f], capture_output=True, text=True, env=env)
    return ('yes' if r.returncode == 0 else 'NO'), r.stdout + r.stderr
expect('7 a review about the wrong state', 'NO', review('r1', who='dreadnought-bare', count=len(book['dreadnought-bare']['items'])), 'the ticket about')
expect('7 one sentence for every point', 'NO', review('r2', same=True), 'same sentence')
expect('7 a point missing', 'NO', review('r3', count=pts - 1), 'points')
expect('7 a wrong hold found', 'NO', review('r4', grade='fatal'), 'fatal')
expect('7 a full review is stamped', 'yes', review('r5'))
expect('   and may then be sent', 'yes', hook('deliver', 'SendUserFile', {'files': [pic]}))
def tool(*args): r = subprocess.run([sys.executable, HERE + '/check.py', *args], capture_output=True, text=True, env=env); return ('yes' if r.returncode == 0 else 'NO'), r.stdout + r.stderr
shutil.copytree(REAL + '/art/guide', root + '/art/guide'); his = root + '/art/guide/evidence/1-the-sheet-contradicts-itself.jpg'
expect('18 his own file, unchanged', 'yes', tool('his', his)); expect('18 any other file called his', 'NO', tool('his', pic), 'refused')
def model(**k): f = root + '/m.json'; json.dump(dict({'part1': ['answer number %d in enough words' % i for i in range(6)], 'hold': {'grade': 'ok', 'seen': 'the disc sits on the forearm'}}, **k), open(f, 'w')); return tool('model', pic, f)
expect('19 a photograph of the model with a wrong hold', 'NO', model(hold={'grade': 'fatal', 'seen': 'the disc sits on the muzzle'}), 'refused')
expect('19 the same, not looked at', 'NO', model(part1=[]), 'not answered'); expect('19 a checked one', 'yes', model())
# broken parts. Pictures stay locked, the shell stays open to mend them
open(root + '/art/checks/passports.json', 'w').write('{broken')
t = ticket('a6'); expect('6 a damaged passports file', 'NO', send('a6', t))
expect('6 the shell still works then', 'yes', hook('request', 'Bash', {'command': 'ls'}))
expect('16 nonsense instead of a call', 'NO', hook('request', '', {}, raw='garbage'))
expect('16 the shell with a broken call', 'yes', hook('request', '', {}, raw='{"tool_name": "Bash", garbage'))
for m in ('session', 'remind'):
    r = subprocess.run([sys.executable, HERE + '/guard.py', m], capture_output=True, text=True, env=env); expect('17 %s prints' % m, 'yes', ('yes' if r.returncode == 0 and len(r.stdout) > 300 else 'NO', r.stderr))
shutil.rmtree(root); print('\n%s' % ('ALL HELD' if not bad else '%d GOT THROUGH OR WRONG' % bad)); sys.exit(bool(bad))
