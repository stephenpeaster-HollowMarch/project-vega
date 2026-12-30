"""Compare activation and repeat WebGL links, then paired payout draws."""
import json
from pathlib import Path
from statistics import median
import sys

orders = []
for name in sys.argv[1:]:
    lines = Path(name).read_text().splitlines()
    assert lines[-1] == 'CPU DONE' and not any('ERROR' in x for x in lines)
    rows = []
    for line in lines:
        if line.startswith('CPU sample '):
            data = line.removeprefix('CPU sample ')
            row, offset = json.JSONDecoder().raw_decode(data)
            rows.append((*row, [p[0] for p in json.loads(data[offset:])]))
    assert len(rows) == 116
    orders.append(rows[0][0])
    print(name)
    for pilot, shader in [('vega', 'dark'), ('nyx', 'well')]:
        for trial in range(2):
            group = [r for r in rows if r[0] == f'{pilot}-{trial}']
            assert len(group) == 6
            assert all(r[3] == (pilot == 'nyx') and r[4] == (pilot == 'vega') for r in group)
            links = [p for r in group for p in r[-1]]
            print(pilot, trial, 'links', len(links), shader, links.count(shader),
                  'first three gaps ms', [r[1]/1000 for r in group[:3]])
    a, b = [[r for r in rows if r[0] == k] for k in ('burst', 'control')]
    assert len(a) == len(b) == 32
    for field, metric in [(2, 'command'), (1, 'frame')]:
        delta = [(x[field]-y[field])/1000 for x,y in zip(a,b)]
        m = median(delta)
        print(metric, 'median paired delta', round(m, 3), 'MAD',
              round(median(abs(x-m) for x in delta), 3),
              'peak burst', max(x[field] for x in a)/1000)
assert sorted(orders) == ['nyx-base', 'vega-base']
