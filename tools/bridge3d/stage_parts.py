#!/usr/bin/env python3
"""stage_parts.py <project folder>: writes stage/parts.json, every file the bridge
loads during setup, what is needed first standing first. The game fetches them one after
the other behind the arcade cabinet (fetch_stage in src/main.gd)."""
import json, os, re, sys
root = sys.argv[1]; path = lambda r: os.path.join(root, r[len('res://'):])
out, seen = [], set()
def walk(r, main=False):
    if r in seen or not os.path.exists(path(r)): return
    seen.add(r)
    if r.endswith('.gd'):
        # staged_image uses the same warmup order but releases its source after setup.
        for p in re.findall(r'(?<![\w#])(?:preload|staged_image)\("(res://[^"]+)"\)', '\n'.join(l for l in open(path(r)).read().split('\n') if not l.strip().startswith('#'))): walk(p, main)
        # A preload further down in a function counts as well: the engine fetches it with the script.
    if not main: out.append(r)
walk('res://src/main.gd', True) # already there when the bridge is asked for
walk('res://stage/bridge.gd')
json.dump(out, open(path('res://stage/parts.json'), 'w')); print(len(out), 'parts of the stage')
