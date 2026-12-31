"""Attribute observed WebGL API wall times within each timed effects sample."""
from collections import Counter
import json
import math
from pathlib import Path
import sys

runs = [json.loads(line) for line in Path(sys.argv[1]).read_text().splitlines()]
assert [r['mode'] for r in runs] == ['train', 'plain', 'early']
for run in runs:
    print(run['mode'], 'effect, elapsed, sync, arms, render, GL total, outside GL, top calls (ms)')
    for i,row in enumerate(run['rows']):
        phases = row['phases']
        assert set(phases) == {'sync','arms','render'}
        elapsed = row['elapsed']
        assert math.isclose(sum(p['elapsed'] for p in phases.values()), elapsed, abs_tol=.001)
        totals = Counter()
        for phase in phases.values():
            for name, stats in phase['calls'].items():
                assert name != 'readPixels'
                assert stats['count'] > 0 and 0 <= stats['max'] <= stats['total']
                totals[name] += stats['total']
            assert sum(s['total'] for s in phase['calls'].values()) <= phase['elapsed']+.001
        assert any(name.startswith('draw') for name in totals)
        gl = sum(totals.values())
        print(row['effect'], i%2+1, *(round(t,1) for t in
              [elapsed, *(phases[k]['elapsed'] for k in ('sync','arms','render')), gl, elapsed-gl]),
              [(k,round(v,1)) for k,v in totals.most_common(3)])
