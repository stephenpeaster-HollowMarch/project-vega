"""Summarize measured WebGL submissions during the Nyx fixture."""
import json
from pathlib import Path
from statistics import median
import sys

report = json.loads(Path(sys.argv[1]).read_text())
rows = report['rows']
assert report['mode'] == 'nyx'
assert [r['frame'] for r in rows] == list(range(-60, 472))
assert rows[60]['before'] == 420 and rows[60]['squad'] == 60
assert [r['frame'] for r in rows if r['blast']] == [351]
assert not rows[59]['visible'] and rows[60]['visible'] and not rows[-1]['visible']
assert rows[411]['before'] > rows[411]['after']
targets = sorted(set().union(*(r['bytes'] for r in rows)))
for r in rows:
    assert r['draws'] >= r['instanced'] > 0
    assert r['instances'] > 0 and r['bytes'] and min(r['bytes'].values()) >= 0
    assert r['writes'].keys() == r['bytes'].keys()
    r['script'] = r['tick'] + r['sync'] + r['well']
    r['total'] = sum(r['bytes'].values())
    r.update({key: r['bytes'].get(key, 0) for key in targets})

keys = 'script tick sync well draws instanced instances links textures blits alloc total'.split() + targets
print('frame range, medians', *keys)
for lo, hi in [(-60, 0), (0, 120), (120, 160), (160, 351), (351, 352), (352, 402), (402, 472)]:
    part = rows[lo+60:hi+60]
    print(lo, hi-1, *(median(r[key] for r in part) for key in keys))
print('blast counts', rows[411]['before'], rows[411]['after'])
for key in ['script', 'total', 'draws']:
    for r in sorted(rows, key=lambda r: -r[key])[:3]:
        print('peak', key, r['frame'], *(r[k] for k in keys))
print('new links', [(r['frame'], r['links']) for r in rows if r['links']])
print('texture calls', sum(r['textures'] for r in rows))
