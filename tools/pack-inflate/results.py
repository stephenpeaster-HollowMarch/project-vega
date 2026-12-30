"""Check matched trials and report main-thread responsiveness separately from throughput."""
import json
from pathlib import Path
from statistics import median
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]/'pack-scheduling'))
from report import trial


def measure(path):
    rows = [json.loads(line) for line in path.read_text().splitlines()]
    samples = {(r['wave'],r['mode'],r['index']):r for r in rows}
    assert len(samples) == len(rows) == 72
    for wave in (2,3):
        assert len({r['size'] for r in rows if r['wave']==wave}) == 1
        for mode in ('main','worker','direct'):
            group = [samples[wave,mode,i] for i in range(1,13)]
            print(wave, mode, 'median elapsed, timer gap, frame gap, worst timer gap ms',
                  *[round(median(r[k] for r in group),2) for k in ('ms','maxTimer','maxFrame')],
                  round(max(r['maxTimer'] for r in group),2),
                  'timer wins vs main', sum(r['maxTimer'] < samples[wave,'main',r['index']]['maxTimer'] for r in group))


def verify(root):
    states = {}
    lines = (root/'inflate.log').read_text().splitlines()
    assert sum(s.endswith('BBINFLATE worker 13211440') for s in lines)==1
    assert not any('BBINFLATE fallback' in s for s in lines)
    assert trial(root,'inflate',states) == trial(root,'delay',states)


if __name__ == '__main__':
    measure(Path(sys.argv[1]))
    if len(sys.argv)>2:
        verify(Path(sys.argv[2]))
