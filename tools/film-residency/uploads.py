"""Check traced stock runs against the uninstrumented baseline."""
from pathlib import Path
import json
import sys
from report import read


def summarize(folder, run):
    base = read(folder, 'stock', 1)
    path = folder / f'trace{run}.log'
    lines = path.read_text().splitlines()
    assert lines[-1] == 'CPU DONE' and len(lines) == 2 * len(base) + 1
    print('run', run, 'step hero action levels submit_ms compressed_calls_ms')
    for i, expected in enumerate(base):
        uploads, film = lines[i*2:i*2+2]
        assert uploads.startswith('CPU uploads ') and film.startswith('CPU film ')
        row = json.loads(film[9:])
        assert row[:3] == expected[:3] and row[5:] == expected[5:], i
        calls = [c for c in json.loads(uploads[12:]) if c[0].startswith('compressed')]
        previous = base[i-1][6] if i else []
        added = set(row[6]) - set(previous)
        # Each pinned sheet has a complete mip chain, 2048 wide at level 0.
        assert len(calls) == len(added)*12, i
        for start in range(0, len(calls), 12):
            chain = calls[start:start+12]
            assert [c[2] for c in chain] == [2048 >> level for level in range(12)]
            assert all(c[0] == 'compressedTexImage2D' and c[1] == 0x8e8c for c in chain)
        if calls:
            ms = sum(c[5]-c[4] for c in calls)
            print(i, ('Vega','Nyx')[row[1]], row[2], len(calls), row[3]/1000, round(ms, 2))


if __name__ == '__main__':
    for run in (1, 2):
        summarize(Path(sys.argv[1]), run)
