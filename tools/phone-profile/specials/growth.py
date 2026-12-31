"""Compare real WebGL crowd uploads, depth draws, active transforms and pixels."""
import json
from pathlib import Path
import sys

sizes = [420, 511, 512, 513, 514, 420, 1024, 1025, 420]


def check(run, start):
    assert run['mode'] == 'growth' and run['capacity'] == start
    rows = run['rows']
    assert len(rows) == len(sizes)
    capacity = start
    for frame, (count, row) in enumerate(zip(sizes, rows)):
        if count > capacity:
            capacity = max(count, capacity * 2)
        assert row['frame'] == frame and row['live'] == row['slots'] == count
        assert row['capacity'] == capacity and row['allies'] == 24
        assert (row['w'], row['h']) == (270, 480)
        assert row['arrayBytes'] == row['bytes']['34962']
        assert len(row['matched'][0]) == 1 and row['matched'][0][0] > 0
        assert row['counts'][0] == [count, count]
        assert row['uploads'] == 1
    return rows


def compare(path):
    before, after, control = map(json.loads, Path(path).read_text().splitlines())
    print('live swarm_before swarm_after array_before array_after alloc_before alloc_after candidate_pixels max_delta control_pixels')
    mismatches = []
    for a, b, c in zip(check(before, 1024), check(after, 512), check(control, 1024)):
        for key in ['active', 'counts', 'draws', 'instances']:
            assert a[key] == b[key] == c[key], (key, a['frame'])
        for row in (a, b, c):
            assert (row['pixels'] == a['pixels']) == (row['diff']['pixels'] == 0)
            if row['diff']['pixels']:
                mismatches.append((row['frame'], row['diff']))
        assert a['arrayBytes'] - b['arrayBytes'] == 48*(a['capacity'] - b['capacity'])
        print(a['live'], a['capacity']*48, b['capacity']*48,
              a['arrayBytes'], b['arrayBytes'], a['alloc'], b['alloc'],
              b['diff']['pixels'], b['diff']['max'], c['diff']['pixels'])
    if mismatches:
        raise SystemExit('Pixel parity failed. Hold the change.')


if __name__ == '__main__':
    compare(sys.argv[1])
