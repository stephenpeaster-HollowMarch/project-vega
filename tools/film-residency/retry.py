"""Compare the single reference against stock, including replacement on swap."""
from pathlib import Path
import sys
from report import read


def compare(folder):
    base = read(folder, 'stock', 1)
    assert base[8][1:3] == [0, 'bare']
    for run in (1, 2):
        for mode in ('stock', 'retry_cache'):
            rows = read(folder, mode, run)
            held = set()
            for row, expected in zip(rows, base, strict=True):
                assert row[1:3] == expected[1:3] and row[-1] == expected[-1]
                if mode == 'retry_cache' and row[2] == 'bare':
                    held = {('vega_bare', 'nyx_bare')[row[1]]}
                assert set(row[6]) == set(expected[6]) | held
                assert 0 <= row[5] - expected[5] <= 3.55 * 2**20
            print(mode, run, 'peak MiB', round(max(r[5] for r in rows)/2**20, 2),
                  'retry submit/readback ms', rows[8][3]/1000, rows[8][4]/1000)


if __name__ == '__main__':
    compare(Path(sys.argv[1]))
