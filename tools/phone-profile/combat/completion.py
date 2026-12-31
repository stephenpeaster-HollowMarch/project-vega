"""Reconcile WebGL completion snapshots with requests for the effects fixture."""
import json
from pathlib import Path
import sys

runs = [json.loads(line) for line in Path(sys.argv[1]).read_text().splitlines()]
assert [r['mode'] for r in runs] == ['train', 'plain', 'early']
early = runs[-1]
probe = early['completion']
assert len(probe['checks']) == len(early['rows']) == 12
preflight = probe.get('preflight', False)
nonblocking = probe['supported'] and not preflight
print('KHR_parallel_shader_compile', probe['supported'], 'preflight', preflight)
print('total probe ms', round(sum(c['ms'] for c in probe['checks']),2))
for i, (row, check) in enumerate(zip(early['rows'], probe['checks'])):
    assert check['index'] == i
    events = [e for e in early['order'] if e['sample'] == i]
    hits = [e for e in events if not e['miss']]
    assert len(hits) == row['hits'] and len(events)-len(hits) == row['misses']
    assert all('check' not in e for e in events if e['miss'])
    if nonblocking:
        assert check['complete'] + check['pending'] == check['waiting']
    if not events:
        continue
    statuses = [e['check'] for e in hits]
    statuses = [s for s in statuses if 'sample' in s]
    if preflight:
        assert all(s['linked'] is True and s['checkedAt'] <= i and s['wait'] >= 0 for s in statuses)
        print('link checks', len(statuses), 'wait ms', round(sum(s['wait'] for s in statuses),2))
    assert all(s['sample'] == i and s['age'] >= 0 for s in statuses)
    ready = sum(s['ready'] is True for s in statuses)
    pending = sum(s['ready'] is False for s in statuses)
    assert ready <= check['complete'] and pending <= check['pending']
    assert ready+pending == (len(statuses) if nonblocking else 0)
    print(row['effect'], 'ready',ready,'pending',pending,'unknown',len(hits)-ready-pending,
          'after snapshot',len(hits)-len(statuses),'misses',row['misses'],
          'query ms', round(check['ms'],2),'sample ms',round(row['elapsed'],1))
