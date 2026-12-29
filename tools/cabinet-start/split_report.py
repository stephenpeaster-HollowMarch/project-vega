"""Compare the cabinet, earliest legal coin input and first game frames."""
import json
from pathlib import Path
import sys


def measure(path):
    lines = Path(path).read_text().splitlines()
    if lines.count('CPU DONE') != 1 or any('ERROR' in l or 'FAIL' in l for l in lines):
        raise ValueError(f'incomplete launch {path}')
    data, = [json.loads(l[4:]) for l in lines if l.startswith('CPU [')]
    split, coin, start, deploy, rows = data
    if not (0 <= coin < start < deploy == len(rows)-4 and rows[coin][1] >= .3
            and rows[start][2] and rows[-1][3] > 0 and rows[-1][4] < 0):
        raise ValueError(f'invalid transition {path}')
    times = [r[0] for r in rows]
    intervals = [b-a for a,b in zip(times,times[1:])]
    if min(intervals) <= 0:
        raise ValueError('non-monotonic frame clock')
    print(path, 'split' if split else 'normal', *(round(v,1) for v in (
        times[0], intervals[0], max(intervals[:start]), times[coin],
        intervals[coin], times[start]-times[coin], times[deploy]-times[start],
        times[deploy], max(intervals[deploy:]))))
    return split


if __name__ == '__main__':
    print('file mode first_ms second_gap_ms max_before_start_ms coin_ms next_gap_ms '
          'coin_to_start_ms start_to_deploy_ms deploy_ms max_after_deploy_ms')
    if [measure(p) for p in sys.argv[1:]] != [False, True, True, False]:
        raise ValueError('expected normal, split, split, normal')
