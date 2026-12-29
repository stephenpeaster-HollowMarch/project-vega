"""Check both launch orders, restored gameplay and separate frame checks."""
import json
from pathlib import Path
import sys


def read(path, grouped, pixels=False, front=False):
    lines = Path(path).read_text().splitlines()
    if lines.count('CPU DONE') != 1 or any('ERROR' in l or 'FAIL' in l for l in lines):
        raise ValueError(f'incomplete launch {path}')
    if pixels:
        (mode, hashes), = [json.loads(l[11:]) for l in lines if l.startswith('CPU pixels ')]
        if mode != grouped or len(hashes) != 6 or len(set(hashes)) < 2:
            raise ValueError(f'bad pixel sequence {path}')
        return hashes
    counts, = [json.loads(l[11:]) for l in lines if l.startswith('CPU groups ')]
    (mode, coin, start, deploy, rows), = [json.loads(l[4:]) for l in lines if l.startswith('CPU [')]
    expected = [grouped,grouped,grouped and not front]
    if mode != grouped or [c > 0 for c in counts] != expected:
        raise ValueError(f'bad grouping {path}')
    if not (0 <= coin < start < deploy == len(rows)-4 and rows[coin][1] >= .3
            and rows[start][2] and rows[-1][3] > 0 and rows[-1][4] < 0):
        raise ValueError(f'invalid transition {path}')
    t = [r[0] for r in rows]
    gaps = [b-a for a,b in zip(t,t[1:])]
    if min(gaps) <= 0:
        raise ValueError('non-monotonic frame clock')
    print(path, counts, *(round(v,1) for v in (
        t[0], gaps[0], gaps[1], t[coin], gaps[coin], t[start], t[deploy], t[deploy+1])))


if __name__ == '__main__':
    front = '--front' in sys.argv
    if front:
        sys.argv.remove('--front')
    if len(sys.argv)!=7:
        raise ValueError('expected four timings and two pixel logs')
    print('file groups first_ms gap1 gap2 coin_ms coin_gap start_ms deploy_ms next_ms')
    for path, grouped in zip(sys.argv[1:5], [True,False,False,True]):
        read(path, grouped, front=front)
    if read(sys.argv[5],True,True) != read(sys.argv[6],False,True):
        raise ValueError('cabinet frame mismatch')
    print('Matched six cabinet frames')
