"""Compare matched preparation and rise intervals in fresh Web loads."""
from collections import Counter
import json
from math import isfinite
from pathlib import Path
import sys


def read(path):
    lines = Path(path).read_text().splitlines()
    if lines.count('CPU DONE') != 1 or any('ERROR' in s or 'FAIL' in s for s in lines):
        raise ValueError(f'Incomplete probe: {path}')
    prep, rise = [], []
    groups = [Counter(), Counter()]
    mode = None
    for line in lines:
        if not line.startswith(('CPU PREP ', 'CPU RISE ')):
            continue
        _, label, values, calls = line.split(' ', 3)
        row = json.loads(values)
        if label == 'PREP':
            variant, index, ms = row
            if rise or index != len(prep) or mode not in (None, variant):
                raise ValueError('Mixed or unordered preparation samples')
            mode = variant
            prep.append(ms)
        else:
            attempt, index, overhead, sync, wait, draw = row
            if attempt != 0 or index != len(rise):
                raise ValueError('Unexpected rise draw')
            rise.append(overhead + sync + wait + draw)
        for name, (count, _) in json.loads(calls).items():
            if name.startswith('link:'):
                groups[int(label == 'RISE')][name[5:]] += count
    if len(prep) != 6 or len(rise) != 8 or not all(isfinite(x) and x > 0 for x in prep + rise):
        raise ValueError('Invalid timing samples')
    if mode not in ('control', 'sword'):
        raise ValueError('Missing preparation mode')
    print(path, 'links before / during', *map(dict, groups))
    return mode, [sum(prep), max(prep), sum(rise[:2]), sum(rise), max(rise),
                  sum(prep + rise), max(prep + rise)]


def report(paths):
    if not paths or len(paths) % 2:
        raise ValueError('Supply adjacent control and sword logs in pairs')
    print('ms: prep, prep peak, first two rise, rise, rise peak, combined, overall peak')
    for i in range(0, len(paths), 2):
        pair = dict(read(path) for path in paths[i:i+2])
        if set(pair) != {'control', 'sword'}:
            raise ValueError('Need one control and one sword trial per pair')
        for mode, values in pair.items():
            print(mode, *(round(x, 1) for x in values))
        print('sword minus control', *(round(a-b, 1) for a,b in zip(pair['sword'], pair['control'])))


if __name__ == '__main__':
    report(sys.argv[1:])
