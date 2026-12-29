#!/usr/bin/env python3
"""Keeps character art true to the approved sheets (docs/art-check.md).
  guard.py request   before an image request: refuses one that shows a heroine without her sheet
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
elif mode == 'session':
    for f in ('docs/queue.md', 'docs/art-check.md', 'art/characters/LOCKS.md', 'art/bosses/LOCKS.md', 'art/enemies/LOCKS.md'): print(open(os.path.join(ROOT, f)).read())
elif mode == 'remind':
    work = open(os.path.join(ROOT, 'docs/queue.md')).read().split('## In work')[-1].split('## ')[0]
    print('Queue (docs/queue.md): a new request goes to the end of the list in that file, finish what is in work first, look there for the next item. Only "front of the line" jumps ahead. In work now: ' + ' '.join(work.split())[:300])
    print('Questions to Stephen: ALWAYS the pop-up with ready answers, one at a time, recommended first, with its picture or video sent in the step DIRECTLY before it and nothing in between, every time, also when it was shown before. The answers go in the pop-up, not in the picture. NEVER a question in the text of a message, not even at the end. ')
    print('Bullet Belles character art: attach the sheet, paste the lock, weapon held naturally and pointing where she faces (facing us = toward the viewer; at rest muzzle up, never on the ground), compare enlarged with the sheet, second look, then Stephen approves. docs/art-check.md')
