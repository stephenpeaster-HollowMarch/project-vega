#!/usr/bin/env python3
"""Replaces the `request` and `deliver` parts of tools/art/guard.py. Keep your own `session` and `remind`.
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
        view = (p.get('views') or {}).get(s.get('side'))
        if t.get('purpose') == 'reference':
            if len(str(t.get('his_yes', ''))) < 2: bad.append('a new reference needs his yes, in his words')
        elif not p.get('approved') is True: bad.append(name + ' is not approved (approved must be exactly true)')
        elif not view: bad.append('NO APPROVED VIEW of %s from "%s". Stop, make that reference first' % (name, s.get('side')))
        elif not any(view in r.get('file', '') for r in refs): bad.append('the approved view %s is not among the refs' % view)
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
    if int(t.get('tries', 0)) >= 3: bad.append('three tries used with the method "%s". Change the method, new ticket' % t.get('method'))
    return bad
def request(call):
    tool, given = call.get('tool_name', ''), call.get('tool_input') or {}
    if tool == 'Bash':
        if re.search(r'rfab', given.get('command', ''), re.I) and re.search(r'img2img|image-generation/(generate|inpaint|upscale)|/video', given['command']): raise No('Picture requests never go through the shell. Use the tool, so that the ticket is checked.')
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
        if not re.search(r'\.(jpe?g|png|webp|gif|mp4|webm|mov|zip)$', f, re.I): continue
        if not os.path.exists(f): raise No('Cannot find %s, so it cannot be checked.' % f)
        if hashlib.sha256(open(f, 'rb').read()).hexdigest() not in book: raise No('NOT CHECKED: %s. Run check.py brief, give it to a fresh reviewer, then check.py pass.' % os.path.basename(f))
if __name__ == '__main__':
    try: {'request': request, 'deliver': deliver}[sys.argv[1]](json.load(sys.stdin))
    except No as e: say_no(str(e))
    except Exception as e: say_no('The guard itself failed (%s: %s). Nothing goes out until it is mended.' % (type(e).__name__, e))
