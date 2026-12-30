"""Compare identical clock samples, including per-pass controls."""
import json
from pathlib import Path
from statistics import median
import sys


def read(path, patched):
    lines = Path(path).read_text().splitlines()
    assert lines[0] == 'CPU mesh 820 168 480' and lines[-1] == 'CPU DONE'
    rows = {}
    shown = set()
    for line in lines[1:-1]:
        if line.startswith('CPU shown '):
            _, _, step, shadow, coin = line.split()
            i = int(step)
            shown.add(i)
            assert shadow == coin == ('false' if patched and i % 8 >= 5 else 'true')
            continue
        i, clock, mask, us, digest = json.loads(line.removeprefix('CPU cost '))
        assert clock == [.55, 1.35, 1.7, 2.35, 2.999, 3.01, 3.5, 3.98][i % 8]
        rows[i, mask] = us/1000, digest
    assert shown == {i for i in range(32) if i % 8}
    assert len(rows) == 128
    for i in range(32):
        blank = rows[i, 0][1]
        if i % 8 in (1, 2):
            assert len({rows[i, m][1] for m in range(4)}) == 4
        if i % 8 >= 5:
            assert all(rows[i, m][1] == blank for m in range(4))
    for label, steps in [('active', range(4)), ('tail', range(5, 8))]:
        indices = [i for i in range(32) if i % 8 in steps]
        print(path, label, 'median ms blank/shadow/coin/both, paired shadow increment')
        print([round(median(rows[i, m][0] for i in indices), 2) for m in range(4)],
              ('both hidden' if patched and label == 'tail' else round(median(rows[i, 3][0]-rows[i, 2][0] for i in indices), 2)))
    return rows


stock = read(sys.argv[1], False)
patched = read(sys.argv[2], True)
assert all(stock[k][1] == patched[k][1] for k in stock)
print('128 matching frame hashes')
