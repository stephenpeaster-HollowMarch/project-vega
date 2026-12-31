"""Compare WebGL draw order with a second baseline as a consistency check."""
import json
from pathlib import Path
import sys

from growth import check


def signature(row):
    crowd, = row['matched'][0]
    calls = row['order']
    assert len(calls) == row['draws']
    assert all(c['program'] > 0 for c in calls)
    swarm = [c for c in calls if crowd in c['buffers']]
    assert len(swarm) == 2
    assert all(c['args'][-1] == row['live'] for c in swarm)
    # Buffer names are expected to change after reallocation.
    return [(c['program'], c['target'], c['depth'], c['name'], tuple(c['args']),
             crowd in c['buffers']) for c in calls]


def compare(path):
    a, b, c = map(json.loads, Path(path).read_text().splitlines())
    for x, y, z in zip(check(a, 1024), check(b, 512), check(c, 1024)):
        base, test = signature(x), signature(y)
        assert base == signature(z) and x['pixels'] == z['pixels']
        assert x['active'] == y['active'] == z['active']
        print(x['live'], 'pixels', y['diff']['pixels'])
        if 'readback' in x:
            for row in (x, y, z):
                assert len(row['readback']) == 4
                for entry in row['readback']:
                    assert entry['instances'] == row['live']
                    assert entry['active'] == row['active']
            assert x['readback'] == z['readback']
            for boundary, left, right in zip(('before color', 'after color', 'before depth', 'after depth'),
                                             x['readback'], y['readback'], strict=True):
                assert ('pixels' in left) == ('pixels' in right)
                print(boundary, 'not sampled' if 'pixels' not in left else
                      'match' if left['pixels'] == right['pixels'] else 'different')
        for name, calls in [('original', base), ('candidate', test)]:
            print(name, 'crowd (draw, program, depth write)',
                  [(i, d[0], d[2]) for i, d in enumerate(calls, 1) if d[-1]])
        print('changed ordinals', [i for i, pair in enumerate(zip(base, test, strict=True), 1)
                                   if pair[0] != pair[1]])


if __name__ == '__main__':
    compare(sys.argv[1])
