"""Reconcile engine stage timings with the enclosing browser interval."""
import json
from pathlib import Path
import sys


def measure(r):
    assert r['parts'] == 133 and not r['forced']
    assert any(m['name'] == 'drawn' for m in r['marks'])
    outer, inner = r['outer'], r['inner']
    assert set(outer) == {'new', 'attach', 'move', 'quality', 'record', 'done'}
    groups = ('camera coast deck fort supplies fragments crowd boss queen hive sword titan '
              'vega vega_film nyx nyx_film haze drop runway threats wrecks troops thresher yard shadows').split()
    assert set(inner) == set(groups)
    order = ['new', 'attach', *groups, 'move', 'quality', 'record', 'done']
    stamps = {**outer, **inner}
    spans = {a: (stamps[b] - stamps[a])/1000 for a, b in zip(order, order[1:])}
    assert min(spans.values()) >= 0
    total = (outer['done'] - outer['new'])/1000
    assert abs(total - sum(spans.values())) < 0.01
    wall = r['end'] - r['begin']
    assert abs(r['interval'] - r['prior'] - wall - r['tail']) < 0.01
    assert abs(wall - total) < 10
    return total, spans


if __name__ == '__main__':
    for path in sys.argv[1:]:
        runs = list(map(json.loads, Path(path).read_text().splitlines()))
        assert [r['warm'] for r in runs] == [False, True]
        for r in runs:
            total, spans = measure(r)
            print('warm', r['warm'], 'interval', round(r['interval'], 1),
                  'prior', round(r['prior'], 1), 'build', round(total, 1), 'tail', round(r['tail'], 1))
            print(' '.join(f'{k}={ms:.1f}' for k, ms in sorted(spans.items(), key=lambda p: -p[1])))
