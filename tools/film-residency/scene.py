"""Check first-use latency and equivalent frames for both commanders."""
import json
from pathlib import Path
import sys

ROUTE = [(0, 'bare'), (0, 'armed'), (0, 'hop'), (0, 'hurt'), (1, 'armed'),
         (1, 'hurt'), (0, 'armed'), (1, 'hop'), (0, 'fall'), (1, 'win')]


def compare(folder):
    reference = None
    for trial in ('eager1', 'lazy1', 'lazy2', 'eager2'):
        lines = (folder / (trial + '.log')).read_text().splitlines()
        assert lines[-1] == 'CPU DONE' and len(lines) == len(ROUTE) + 1
        rows = [json.loads(line.removeprefix('CPU film ')) for line in lines[:-1]]
        frames = [r[-1] for r in rows]
        if reference is None:
            reference = frames
        assert frames == reference and len(set(frames)) >= 9
        cache = set()
        print(trial, 'step action submit_ms through_readback_ms texture_MiB')
        for i, (row, (hero, action)) in enumerate(zip(rows, ROUTE, strict=True)):
            assert row[:3] == [trial[:-1], hero, action]
            prefix = ('vega_', 'nyx_')[hero]
            if trial.startswith('eager'):
                cache.update([prefix+'play', prefix+'scene'])
            if action != 'bare':
                cache.discard(prefix+'bare')
            cache.add(prefix + {'bare': 'bare', 'armed': 'play'}.get(action, 'scene'))
            assert set(row[6]) == cache, (trial, i, row[6], cache)
            print(i, action, row[3]/1000, row[4]/1000, round(row[5]/2**20, 2))


if __name__ == '__main__':
    compare(Path(sys.argv[1]))
