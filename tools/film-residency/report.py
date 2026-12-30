"""Validate matched routes and summarize live texture bytes and reload stalls."""
from pathlib import Path
import json
import sys


def read(folder, mode, run):
    lines = (folder / f'{mode}{run}.log').read_text().splitlines()
    assert lines[-1] == 'CPU DONE' and not any('ERROR' in s or 'FAIL' in s for s in lines)
    rows = [json.loads(s.removeprefix('CPU film ')) for s in lines if s.startswith('CPU film ')]
    assert len(rows) == 25 and all(r[0] == mode for r in rows)
    assert len(set(r[-1] for r in rows)) >= 6
    for r in rows:
        hero = ('vega', 'nyx')[r[1]]
        assert hero+'_play' in r[6]
        if r[2] in ('preload','victory'):
            assert hero+'_hip' in r[6]
        if r[2] == 'bare':
            assert hero+'_bare' in r[6]
    return rows


def compare(folder):
    base = read(folder, 'stock', 1)
    for run in (1, 2):
        for mode in ('stock','release','evict'):
            rows = read(folder, mode, run)
            assert [(r[1:3], r[-1]) for r in rows] == [(r[1:3], r[-1]) for r in base]
            print(mode, run, 'peak MiB', round(max(r[5] for r in rows)/2**20, 2))
            for i in (2,3,7,12,14,15,16,19,20,24):
                row = rows[i]
                print(i, row[2], 'retained/saved MiB', round(row[5]/2**20, 2),
                      round((base[i][5]-row[5])/2**20, 2),
                      'submit/readback ms', row[3]/1000, row[4]/1000)


if __name__ == '__main__':
    compare(Path(sys.argv[1]))
