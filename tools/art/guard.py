#!/usr/bin/env python3
"""Keeps character art true to the approved sheets (docs/art-check.md).
  guard.py request   before an image request: refuses one that shows a heroine without her sheet
  guard.py deliver   before a picture or film goes to Stephen: refuses one without the stamp of tools/art/check.py
  guard.py session   at session start: prints the rules and the locks
  guard.py remind    on every message: one line"""
import json, os, re, sys
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
WHO = {'vega': r'\bvega\b|white (tousled )?hair|(white|silver) braid', 'nyx': r'\bnyx\b|twin ?tails|violet hair|purple hair'}
# The bosses and enemies: words that name them, and what a link to their sheet looks like.
THEM = {'dreadnought': (r'\bdreadnought\b|red war robot', r'phase[12][^/]*\.jpg|dreadnought/|/robot[^/]*\.jpg'),
        'hive-queen': (r'\bhive queen\b|wasp queen', r'(hive-)?queen[-/]sheet\.jpg'),
        'thresher': (r'\bthresher\b', r'thresher[-/]sheet\.jpg'),
        'raider': (r'\braiders?\b|red (robot )?soldiers?', r'raider([-/]sheet)?\.jpg'),
        'runner': (r'\brunner robot\b|bomb runner', r'runner[-/]sheet\.jpg'),
        'mantis': (r'\bmantis\b', r'mantis[-/]sheet\.jpg'),
        'crawler': (r'\bcrawler\b', r'crawler[-/]sheet\.jpg'),
        'wasp': (r'\bwasp soldier\b', r'wasp[-/]sheet\.jpg'),
        'worker': (r'\bsaw worker\b|worker robot', r'worker[-/]sheet\.jpg'),
        'brute': (r'\bfurnace (brute|robot)\b', r'brute[-/]sheet\.jpg'),
        'racer': (r'\bdrill racer\b', r'racer[-/]sheet\.jpg')}
mode = sys.argv[1] if len(sys.argv) > 1 else ''
if mode == 'request':
    call = json.load(sys.stdin)
    given = call.get('tool_input') or {}
    # The same request through the plain API door (December 30: it went round this guard all evening).
    if 'path' in given:
        if not re.search('image|video|img2', str(given['path'])) or not isinstance(given.get('body'), dict): sys.exit()
        given = given['body']
    # NO APPROVED REFERENCE, NO ART (Stephen, December 30). Before every request everything that will be in the
    # picture is written down: art/checks/job.json {"subjects": ["name", ...], "purpose": "art"} or
    # {"subjects": [...], "purpose": "reference", "his_yes": "his words"} for the reference picture itself.
    import time
    def refuse(why): print(json.dumps({'hookSpecificOutput': {'hookEventName': 'PreToolUse', 'permissionDecision': 'deny', 'permissionDecisionReason': why}})); sys.exit()
    job = os.path.join(ROOT, 'art/checks/job.json'); RULE = ' Rule: no approved reference, no art. Stop, ask Stephen in a pop-up whether to make the reference picture, show it, wait for his yes, save it in art/checks/passports.json, then go on (docs/art-check.md).'
    if not os.path.exists(job) or time.time() - os.path.getmtime(job) > 900: refuse('Write art/checks/job.json first: every character, object and item that will be in the picture.' + RULE)
    job = json.load(open(job)); known = json.load(open(os.path.join(ROOT, 'art/checks/passports.json')))
    if not job.get('subjects'): refuse('job.json names nothing that is in the picture.' + RULE)
    if job.get('purpose') == 'reference':
        if len(str(job.get('his_yes', ''))) < 2: refuse('A reference picture is only made after Stephen said yes to making it.' + RULE)
    else:
        lacking = [n for n in job['subjects'] if not (known.get(n) or {}).get('approved')]
        if lacking: refuse('No approved reference for: ' + ', '.join(lacking) + '.' + RULE)
    prompt = str(given.get('prompt', '')).lower()
    pictures = json.dumps({k: v for k, v in given.items() if k != 'prompt'}).lower()
    has = {n: bool(re.search(r'%s[-/]sheet(-front)?\.jpg' % n, pictures)) for n in WHO}
    missing = [n for n, words in WHO.items() if re.search(words, prompt) and not has[n]]
    if not missing and re.search(r'heroine|commander', prompt) and not any(has.values()): missing = ['her']
    missing += [n for n, (words, link) in THEM.items() if re.search(words, prompt) and not re.search(link, pictures)]
    video = 'video' in call.get('tool_name', '')
    if missing:
        why = 'Character art without the sheet of: %s. Attach art/{characters,bosses,enemies}/<name>/sheet.jpg by link, paste LOCKS.md, and write out hands and weapon direction (docs/art-check.md).' % ', '.join(missing)
        out = {'hookEventName': 'PreToolUse'}
        # A video takes only its first picture, so that one must have passed the check already.
        out.update({'additionalContext': why + ' For video: the first picture must have passed the art check and have his approval.'} if video else {'permissionDecision': 'deny', 'permissionDecisionReason': why})
        print(json.dumps({'hookSpecificOutput': out}))
elif mode == 'deliver':
    import hashlib
    files = (json.load(sys.stdin).get('tool_input') or {}).get('files') or []
    book = os.path.join(ROOT, 'art/checks/stamps.json'); book = json.load(open(book)) if os.path.exists(book) else {}
    bad = [f for f in files if re.search(r'\.(jpe?g|png|webp|gif|mp4|webm|mov)$', f, re.I) and os.path.exists(f) and hashlib.sha256(open(f, 'rb').read()).hexdigest() not in book]
    if bad: print(json.dumps({'hookSpecificOutput': {'hookEventName': 'PreToolUse', 'permissionDecision': 'deny', 'permissionDecisionReason': 'NOT CHECKED: %s. Stephen sees no picture or film without the stamp. tools/art/check.py brief <file> <who>, give that text to a FRESH agent, save its JSON, check.py pass <file> <json>. No character in it, or only the running game: check.py free <file> <why>. docs/art-check.md' % ', '.join(map(os.path.basename, bad))}}))
elif mode == 'session':
    for f in ('docs/queue.md', 'docs/art-check.md', 'art/characters/LOCKS.md', 'art/bosses/LOCKS.md', 'art/enemies/LOCKS.md'): print(open(os.path.join(ROOT, f)).read())
elif mode == 'remind':
    work = open(os.path.join(ROOT, 'docs/queue.md')).read().split('## In work')[-1].split('## ')[0]
    print('Queue (docs/queue.md): a new request goes to the end of the list in that file, finish what is in work first, look there for the next item. Only "front of the line" jumps ahead. In work now: ' + ' '.join(work.split())[:300])
    print('Questions to Stephen: ALWAYS the pop-up with ready answers, one at a time, recommended first, with its picture or video sent in the step DIRECTLY before it and nothing in between, every time, also when it was shown before. The answers go in the pop-up, not in the picture. NEVER a question in the text of a message, not even at the end. ')
    print('HARD RULE (Stephen, December 30): no picture or film goes to him before a FRESH reviewer has checked it against the sheet point by point, above all HOW things are held and worn. The guard refuses it without the stamp (tools/art/check.py).')
    print('Bullet Belles character art: attach the sheet, paste the lock, weapon held naturally and pointing where she faces (facing us = toward the viewer; at rest muzzle up, never on the ground), compare enlarged with the sheet, second look, then Stephen approves. docs/art-check.md')
