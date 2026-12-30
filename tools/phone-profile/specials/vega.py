"""Compare two activations on the same loaded stage."""
from collections import Counter
import json
from pathlib import Path
from statistics import median
import sys

report = json.loads(Path(sys.argv[1]).read_text())
assert report['mode'] == 'vega' and len(report['rows']) == 962
keys = 'script tick sync surge swarm allies overlay draws instanced total array uniform'.split()
for run in range(2):
    rows = [r for r in report['rows'] if r['parts'][0] == run]
    assert [r['frame'] for r in rows] == list(range(-60, 421))
    assert rows[60]['before'] == 420 and rows[60]['squad'] == 60
    active = [r['frame'] for r in rows if r['visible']]
    assert active == list(range(len(active))) and 299 <= len(active) <= 301
    for r in rows:
        _, r['surge'], r['swarm'], r['allies'], r['arcs'] = r['parts']
        r['overlay'] = r['well']
        r['script'] = r['tick'] + r['sync'] + r['overlay']
        assert r['sync'] >= r['surge'] + r['swarm'] + r['allies']
        assert r['draws'] >= r['instanced'] > 0
        r['array'] = r['bytes']['34962']
        r['uniform'] = r['bytes']['35345']
        r['total'] = sum(r['bytes'].values())
        assert r['total'] >= r['array'] + r['uniform'] > 0
    assert any(r['arcs'] for r in rows) and not any(r['arcs'] for r in rows if not r['visible'])
    state = [(r['before'], r['after'], r['squad'], r['visible'], r['arcs']) for r in rows]
    if run:
        assert state == first
    else:
        first = state
    print('run', run+1, 'active frames', len(active))
    print('median or individual peak', *keys)
    for label, part in [('lead', rows[:60]), ('tap', rows[60:61]),
                        ('active', rows[60:60+len(active)]), ('tail', rows[60+len(active):])]:
        print(label, *(median(r[k] for r in part) for k in keys))
    for r in sorted(rows, key=lambda r: -r['script'])[:3]:
        print(r['frame'], *(r[k] for k in keys))
    for k in ['links','created','textures','alloc']:
        events = [(r['frame'], r[k]) for r in rows if r[k]]
        print(k, sum(n for _, n in events), 'first events', events[:6])
    for k in ['swarmSize','allySize']:
        print(k, Counter(r[k] for r in rows))

for key in ['draws', 'instances', 'bytes', 'blits', 'textures']:
    changes = [(a['frame'], a[key], b[key]) for a, b in
               zip(report['rows'][:481], report['rows'][481:]) if a[key] != b[key]]
    print(key, 'different frames', len(changes), 'first', changes[:1])
