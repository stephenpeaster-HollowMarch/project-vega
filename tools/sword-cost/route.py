"""Compare two matched boss routes, including the actual first attack."""
import json
from pathlib import Path
from statistics import median
import sys


def read(path):
    lines = Path(path).read_text().splitlines()
    if lines.count('CPU DONE') != 1 or any('ERROR' in line or 'FAIL' in line for line in lines):
        raise ValueError(f'Failed launch: {path}')
    route, guns, rise, links = [], [], [], []
    for line in lines:
        if not line.startswith(('CPU GUN ', 'CPU RISE ')):
            continue
        _, phase, data, calls = line.split(' ', 3)
        row = json.loads(data)
        if phase == 'GUN':
            index, tick, move, used, rings, troops, elapsed, draw = row
            if rise or index != len(guns) or tick != index * 24:
                raise ValueError('Incomplete gun-phase trace')
            route.append(row[:6])
            guns.append(elapsed)
        else:
            attempt, index, overhead, sync, wait, draw = row
            if attempt or index != len(rise):
                raise ValueError('Unexpected rise sequence')
            rise.append(overhead + sync + wait + draw)
        for name, (count, _) in json.loads(calls).items():
            if name in ('link:sheet', 'link:sword'):
                links.append((phase, index, name, count))
    if len(guns) < 13 or len(rise) != 8 or not any(row[2] and (row[3] or row[4]) for row in route):
        raise ValueError('Expected artillery and eight rise samples')
    print(path, len(guns), 'gun samples, first drawn special',
          next(row for row in route if row[2] and (row[3] or row[4])))
    print('links', links)
    print('ms: prep pair, rise pair, all rises, gun median, whole route, peak from sample 10')
    print(*(round(x, 1) for x in (sum(guns[10:12]), sum(rise[:2]), sum(rise),
                                   median(guns), sum(guns + rise), max(guns[10:] + rise))))
    return route, [(phase, index) for phase, index, name, count in links if name == 'link:sword']


def compare(control, trial):
    a, cold = read(control)
    b, warm = read(trial)
    if a != b:
        raise ValueError('Different battle samples')
    if cold != [('RISE', 0)] or warm != [('GUN', 10)]:
        raise ValueError('Expected cold and warmed sword programs')


if __name__ == '__main__':
    compare(*sys.argv[1:])
