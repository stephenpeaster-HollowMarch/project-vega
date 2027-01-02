#!/usr/bin/env python3
"""The lock of the art guide (docs/art-guide.md, section J). Called by the hooks in .claude/settings.json:
request (before a picture is paid for), deliver (before Stephen gets one), session, remind.
One TICKET per picture: art/checks/tickets/<id>.json (see ticket-example.json). The prompt starts with [<id>].
Whatever goes wrong in here, the answer is NO: a guard that crashes must not open the door."""
import hashlib, json, os, re, sys
ROOT = os.environ.get('ART_ROOT') or os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
at = lambda *p: os.path.join(ROOT, 'art', 'checks', *p)
load = lambda *p: json.load(open(at(*p)))
FREE = r'^/api/(chat|tokens?|user|music|sound|tts|text-to-speech|transcri|3d|image-generation/(job|gallery|read-metadata|models|img2img-models|guide)|video-editor/extract-frame)'
class No(Exception): pass
def say_no(why):
    print(json.dumps({'hookSpecificOutput': {'hookEventName': 'PreToolUse', 'permissionDecision': 'deny', 'permissionDecisionReason': why}})); sys.exit(0)
def exact_film(t):
    """Stephen's one exception to the sheet (December 31, 10:14 PM, pop-up: "Yes, exact pictures"): a film of a move in the
    game with its exact first and last picture. Only those two, and each is a picture out of the game or was drawn with the sheet."""
    refs = t.get('refs') or []
    if t.get('purpose') != 'film of a move in the game' or len(refs) != 2: return False
    for r in refs:
        by = str(r.get('made_by', ''))
        if by == 'the game': continue
        if not by or not os.path.exists(at('tickets', by + '.json')): return False
        drawn = [x.get('file', '') for x in load('tickets', by + '.json').get('refs') or []]; book = load('passports.json')
        for q in t.get('subjects') or []: # the whole reference that the book names for this subject was attached when the picture was drawn
            name = '%s-%s' % (q['who'], q['state']) if q.get('state') else q['who']; sheet = (book.get(name) or {}).get('sheet')
            if not sheet or not any(sheet in f or 'art/sheets/%s.jpg' % name in f for f in drawn): return False
    return True
ARMED = r'\b(cannon|gun|guns|rifle|pistol|sword|blade|shield|hammer|staff|launcher|flamethrower|weapon|weapons)\b'
def key_of(file):
    """A picture is known by its content, not by its name: a changed picture has to be looked at again."""
    m = re.search(r'raw\.githubusercontent\.com/[^/]+/[^/]+/(?:claude/[\w.-]+|main)/(.+)$', file); f = os.path.join(ROOT, m[1] if m else file)
    return hashlib.sha256(open(f, 'rb').read()).hexdigest() if os.path.exists(f) else file
def hold_faults(t):
    """ACT IT OUT FIRST (Stephen, January 1, pop-ups "Yes, with the lock" and "Yes, all three"): the hold is built once in 3D and approved by him, every picture
    attached to the order was looked at and shows that hold or none, and a set with a known fault is checked to the end before anything new is made from it."""
    book = lambda n: load(n) if os.path.exists(at(n)) else {}
    plans, seen, sets, bad, refs = book('holds.json'), book('seen.json'), book('sets.json'), [], t.get('refs') or []
    text = re.sub(r'\b(no|not|without) [^.,;:]*', '', str(t.get('prompt', '')).lower())
    if not t.get('holds') and re.search(ARMED, text): bad.append('the prompt speaks of a "%s", the ticket says nothing is held ("holds")' % re.search(ARMED, text)[1])
    for h in t.get('holds') or []:
        if h.get('acted_out') == 'not held':
            if not str(h.get('carried_by', '')).startswith('nothing'): bad.append('"%s" is carried by %s, so it is held: act it out first' % (h.get('thing'), h.get('carried_by')))
            continue
        n = h.get('acted_out'); p = plans.get(n)
        if not p: bad.append('ACT IT OUT FIRST: the hold of the %s was never built ("acted_out": a name in holds.json)' % h.get('thing')); continue
        bad += ['the hold "%s" does not say: %s' % (n, k) for k in ('weight', 'right_hand', 'left_hand', 'points') if len(str(p.get(k, ''))) < 12]
        if not p.get('picture') or not os.path.exists(os.path.join(ROOT, p['picture'])): bad.append('the hold "%s" has no picture of the 3D figure' % n)
        if len(str(p.get('his_yes', ''))) < 10: bad.append('Stephen has not approved the hold "%s"' % n)
        # Stephen, January 2: "it needs to look like the gun is pointing downrange towards the approaching enemies". The hands were measured, the direction never was.
        if 'battle' in str(t.get('scene', '')):
            a = p.get('aim') or {}; off = a.get('off')
            if len(str(a.get('at', ''))) < 12 or not isinstance(off, (int, float)): bad.append('WHERE DOES IT POINT? The hold "%s" has no direction measured with the camera of the game ("aim": at, off in degrees, in_motion)' % n)
            elif abs(off) > 12: bad.append('the hold "%s" points %s degrees past the enemies' % (n, off))
            elif len(str(a.get('in_motion', ''))) < 12: bad.append('the hold "%s" was never seen in motion on the real bridge' % n)
        for r in refs:
            g = (seen.get(key_of(r.get('file', ''))) or {}).get(n) or {}
            if g.get('grade') not in ('same', 'none') or len(str(g.get('seen', ''))) < 15: bad.append('%s %s' % (r.get('file'), 'SHOWS ANOTHER HOLD than "%s": %s' % (n, g.get('seen')) if g.get('grade') == 'different' else 'was not compared with the hold "%s" (check.py refs)' % n))
    if not t.get('set_name'): bad.append('no "set_name": which pictures are made the same way? A name in sets.json, or "single"')
    elif t['set_name'] != 'single' and t['set_name'] not in sets: bad.append('the set "%s" is not in sets.json' % t['set_name'])
    for n, q in sets.items():
        mine = t.get('set_name') == n or any(re.search(q['files'], r.get('file', '')) for r in refs); left = [f for f in q.get('check') or [] if f not in (q.get('found') or {})]
        if mine and left: bad.append('the set "%s" has a known fault (%s) and %d of its pictures are not checked for it yet: check.py set' % (n, q.get('fault'), len(left)))
        for r in refs:
            for f, x in (q.get('found') or {}).items():
                if x.get('grade') == 'bad' and r.get('file', '').endswith(f): bad.append('%s has the fault itself: %s' % (f, x.get('seen')))
    return bad
def other_hold(t, view):
    """The approved view itself shows another hold than the one that is ordered, a stranger said so: then it may go along with arms and weapon painted over (crop_of), for hair, clothes and line."""
    seen = (load('seen.json') if os.path.exists(at('seen.json')) else {}).get(key_of(view)) or {}
    return any((seen.get(h.get('acted_out')) or {}).get('grade') == 'different' for h in t.get('holds') or [])
def ticket_faults(t):
    """What is wrong with a ticket, before a single picture is paid for."""
    book, story, bad = load('passports.json'), load('story.json'), []
    if t.get('scene') not in story: bad.append('scene "%s" is not in story.json' % t.get('scene'))
    if not t.get('subjects'): bad.append('no subjects')
    refs = t.get('refs') or []
    for s in t.get('subjects') or []:
        name = '%s-%s' % (s['who'], s['state']) if s.get('state') else s['who']; p = book.get(name)
        must = (story.get(t.get('scene')) or {}).get(s['who'])
        if must is None: bad.append('%s is not in this scene, says story.json' % s['who'])
        elif must != s.get('state'): bad.append('in "%s" %s is in state "%s", the ticket says "%s"' % (t['scene'], s['who'], must, s.get('state')))
        if not p: bad.append('no passport ' + name); continue
        view = (p.get('views') or {}).get(s.get('side')); sheet = p.get('sheet') or ''
        # Stephen, December 31: "you should always reference its full reference materials, including its entire reference sheet. Every single time."
        exact = exact_film(t)
        if t.get('purpose') != 'reference' and name != 'lettering' and not exact:
            if not sheet: bad.append('NO REFERENCE SHEET of %s. Stop, make it first' % name)
            elif not any(sheet in r.get('file', '') or 'art/sheets/%s.jpg' % name in r.get('file', '') for r in refs): bad.append('the whole reference sheet of %s (%s) is not among the refs' % (name, sheet))
        if t.get('purpose') == 'reference':
            if len(str(t.get('his_yes', ''))) < 2: bad.append('a new reference needs his yes, in his words')
        elif not p.get('approved') is True: bad.append(name + ' is not approved (approved must be exactly true)')
        elif not view: bad.append('NO APPROVED VIEW of %s from "%s". Stop, make that reference first' % (name, s.get('side')))
        elif not exact and not any(view in r.get('file', '') or r.get('crop_of') == view and other_hold(t, view) for r in refs): bad.append('the approved view %s is not among the refs' % view)
    for i, r in enumerate(refs, 1):
        for k in ('file', 'take', 'ignore'):
            if not r.get(k): bad.append('ref %d has no "%s" (what to take from it, what to ignore, or "nothing")' % (i, k))
    for h in t.get('holds') or []:
        for k in ('thing', 'carried_by', 'touches', 'points', 'in_front', 'behind'):
            if not h.get(k): bad.append('hold "%s" has no "%s"' % (h.get('thing'), k))
    text = re.sub(r'\bno [^.,;:]*', '', str(t.get('prompt', '')).lower())   # "no soldiers" does not put one in the picture
    for who, words in load('words.json').items():
        if re.search(words, text) and who not in [s['who'] for s in t.get('subjects') or []]: bad.append('the prompt speaks of %s, the ticket does not list it' % who)
    if t.get('holds') is None: bad.append('no "holds" (write [] if nothing is held or worn)')
    bad += hold_faults(t)
    if int(t.get('tries', 0)) >= 3: bad.append('three tries used with the method "%s". Change the method, new ticket' % t.get('method'))
    return bad
def request(call):
    tool, given = call.get('tool_name', ''), call.get('tool_input') or {}
    if tool in ('TaskStop', 'KillShell', 'BashOutput'): return # stopping or reading a background command orders nothing (blocked by mistake in the night of January 2)
    if tool == 'Bash':
        # A finished film or picture, ordered with a ticket, may be fetched from the storage (Stephen, January 1, pop-up: "Yes, this film and later ones").
        # Only the exact address of one finished file is left out of the check. Whatever can order something is still stopped.
        text = re.sub(r'https://rfab-media\.s3\.us-east-1\.amazonaws\.com/(videos|images)/generated/[\w-]+\.(mp4|jpg|png)(?![\w./?])', '', given.get('command', ''))
        if re.search(r'rfab', text, re.I) and re.search(r'img2img|image-generation/(generate|inpaint|upscale)|/video', text): raise No('Picture requests never go through the shell. Use the tool, so that the ticket is checked.')
        return
    if 'path' in given:
        if str(given.get('method', 'GET')).upper() == 'GET' or re.search(FREE, str(given['path'])): return
        body = given.get('body'); given = json.loads(body) if isinstance(body, str) else (body or {})
    prompt = str(given.get('prompt', '')); m = re.match(r'\[([\w.-]+)\]', prompt)
    if not m: raise No('The prompt must start with its ticket: [name]. Write art/checks/tickets/<name>.json first.')
    t = load('tickets', m[1] + '.json'); bad = ticket_faults(t)
    if prompt[m.end():].strip() != str(t.get('prompt', '')).strip(): bad.append('the prompt sent is not the prompt on the ticket')
    sent = json.dumps({k: v for k, v in given.items() if k != 'prompt'})
    bad += ['ref not attached: ' + r['file'] for r in t.get('refs') or [] if r.get('file') and r['file'] not in sent]
    if bad: raise No('Ticket %s: ' % m[1] + '; '.join(bad))
    t['tries'] = int(t.get('tries', 0)) + 1; json.dump(t, open(at('tickets', m[1] + '.json'), 'w'), indent=1)
def deliver(call):
    files = (call.get('tool_input') or {}).get('files') or []; book = load('stamps.json') if os.path.exists(at('stamps.json')) else {}
    for f in files:
        # A film prompt only goes out with the stamp of film_check.py (docs/kling-prompts.md). Any file name, any ending.
        if os.path.exists(f) and os.path.getsize(f) < 200000 and re.search(r'\.(txt|md|html?|json|rtf|csv)$|/[^./]+$', f, re.I):
            words = open(f, errors='replace').read()
            if re.search(r'@Image\s*1', words) and re.search(r'TIMELINE|AVOID|Video Concept|Prohibited|\bShot 1\b|9:16', words) and hashlib.sha256(open(f, 'rb').read()).hexdigest() not in book:
                raise No('FILM PROMPT NOT CHECKED: %s. Read docs/kling-prompts.md, then film_check.py look, brief to a stranger, pass.' % os.path.basename(f))
        if not re.search(r'\.(jpe?g|png|webp|gif|mp4|webm|mov|zip)$', f, re.I): continue
        if not os.path.exists(f): raise No('Cannot find %s, so it cannot be checked.' % f)
        if hashlib.sha256(open(f, 'rb').read()).hexdigest() not in book: raise No('NOT CHECKED: %s. Run check.py brief, give it to a fresh reviewer, then check.py pass.' % os.path.basename(f))
def queue():
    items = re.findall(r'^(\d+)\. (.*)$', open(os.path.join(ROOT, 'docs/queue.md')).read(), re.M)
    return [(n, re.sub(r'\(.*?\)', '', x).strip()) for n, x in items if int(n) >= 96 and not x.startswith('DONE')]
def session():
    """What a new or shortened conversation gets. Short, because a long text is cut off after the first page."""
    print('# SHORT VERSION. Read this before every single picture' + open(os.path.join(ROOT, 'docs/art-guide.md')).read().split('# SHORT VERSION. Read this before every single picture')[-1].rstrip())
    print('\n# Still open in docs/queue.md. READ THAT FILE for his exact words and his rules')
    print('\n'.join('%s. %s' % (n, x[:110]) for n, x in queue()))
    d = at('tickets')
    for f in sorted(os.listdir(d)) if os.path.isdir(d) else []:
        if f.endswith('.json'):
            t = json.load(open(os.path.join(d, f)))
            if not t.get('done'): print('OPEN TICKET %s: %s, method "%s", tries %s' % (f[:-5], t.get('scene'), t.get('method'), t.get('tries')))
def remind():
    print('Queue (docs/queue.md), still open: ' + '; '.join('%s %s' % (n, x[:46]) for n, x in queue()) + '. A new request goes to the end of that file, finish what is in work first. Only "front of the line" jumps ahead.')
    print('Questions to Stephen: ALWAYS the pop-up with ready answers, one at a time, recommended first, its picture or video goes out ALONE in an earlier step and small, then one line of text that it is there, then at least twenty seconds of other work, and only then the pop-up in a step of its own (Stephen, December 31: I do not see the picture?). NEVER a question in the text of a message.')
    print('FILM PROMPTS (Kling, cutscenes, QTE): read docs/kling-prompts.md completely EVERY time, before writing and before giving one to Stephen. film_check.py look, a stranger, pass. One prompt at a time, copied from the stamped file, with its pictures and the APP settings (length!).')
    print('Art: docs/art-guide.md, the SHORT VERSION before every single picture. No approved view of this state from this side: stop, ask, make the reference. One picture, look, then the next. A fresh reviewer before he sees it. Never say "it is right", say what you see. NEW ART IS ALWAYS GENERATED, with the WHOLE reference sheet attached, never cut, pasted, turned or cloned together unless he says yes to that one case. Every animation: every single picture enlarged, limbs and outlines counted by a fresh reviewer (check.py frames, gamebrief, game). A known fault is mended or told, never covered up.')
if __name__ == '__main__':
    mode = sys.argv[1] if len(sys.argv) > 1 else ''
    if mode in ('session', 'remind'): {'session': session, 'remind': remind}[mode](); sys.exit(0)
    raw = sys.stdin.read()
    try: {'request': request, 'deliver': deliver}[mode](json.loads(raw))
    except No as e: say_no(str(e))
    except Exception as e:
        # A broken guard keeps pictures locked, but never the shell: it is needed to mend the guard.
        if re.search(r'"tool_name"\s*:\s*"Bash"', raw): sys.exit(0)
        say_no('The guard itself failed (%s: %s). Nothing goes out until it is mended.' % (type(e).__name__, e))
