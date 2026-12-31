"""Compare actual first-use LINK_STATUS timings for the same trained programs."""
from contextlib import redirect_stdout
from io import StringIO
import json
import math
from pathlib import Path
from statistics import median
import sys

from matrix import LINK, TYPE, check


def compare(runs):
    training, *trials = runs
    assert [r['trial'] for r in runs] == ['train', 'repeat1', 'repeat2', 'repeat3']
    reference = [(e['sample'], e['idx']) for e in trials[0]['order']]
    timings = {}
    for trial in trials:
        # Apply the same image, GL sequence, submission and miss checks as baseline.
        with redirect_stdout(StringIO()):
            check([training, dict(trial, trial='baseline')])
        assert [(e['sample'], e['idx']) for e in trial['order']] == reference
        for i, row in enumerate(trial['rows']):
            events = [e for e in trial['order'] if e['sample'] == i]
            waits = []
            for e in events:
                assert len(e['linkWaits']) == 1
                ms = e['linkWaits'][0]
                assert math.isfinite(ms) and ms >= 0
                timings.setdefault((e['idx'], row['effect']), []).append(ms)
                waits.append(ms)
            sequence = row['phases']['render']['sequence']
            assert sorted(waits) == sorted(ms for key, ms in sequence if key == LINK)
    assert len(timings) == 34 and all(len(v) == 3 for v in timings.values())
    return timings


def fire_boundaries(trials):
    """Report the first type query after each group of draws, by draw ordinal."""
    boundaries = {}
    reference = None
    for trial in trials:
        sequence = trial['rows'][0]['phases']['render']['sequence']
        keys = [key for key, _ in sequence]
        if reference is None:
            reference = keys
        assert keys == reference
        draws = pending = 0
        for key, ms in sequence:
            if key.startswith(('drawArrays', 'drawElements')):
                draws += 1
                pending += 1
            elif key == TYPE and pending:
                boundaries.setdefault((draws, pending), []).append(ms)
                pending = 0
    for (draws, pending), values in boundaries.items():
        print('fire after draw', draws, 'group size', pending, 'first type ms',
              *(round(v, 1) for v in values))


def report(timings):
    print('program effect restart1_ms restart2_ms restart3_ms median_ms')
    for (idx, effect), values in sorted(timings.items(), key=lambda item: -median(item[1])):
        print(idx, effect, *(round(ms, 1) for ms in [*values, median(values)]))
    for effect in sorted({key[1] for key in timings}):
        group = [v for (_, name), v in timings.items() if name == effect]
        print(effect, 'total_ms', *(round(sum(col), 1) for col in zip(*group)))
    print('at least 5 ms every restart', [idx for (idx, _), v in timings.items() if min(v) >= 5])


if __name__ == '__main__':
    runs = [json.loads(line) for line in Path(sys.argv[1]).read_text().splitlines()]
    report(compare(runs))
    fire_boundaries(runs[1:])
