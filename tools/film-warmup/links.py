"""Check shader sources from four fresh pages against the 9bd18e5 fixture."""
from collections import Counter
import json
from pathlib import Path
import re
import sys


def programs(events):
    result = Counter()
    for first, second in events:
        if isinstance(first, int):  # texSubImage2D dimensions
            continue
        assert isinstance(first, str) and isinstance(second, str)
        names = set(re.findall(r'\bm_\w+', first + '\n' + second))
        sword = {'m_film', 'm_plain', 'm_dust', 'm_burn', 'm_box'} <= names
        siege = {'m_cel', 'm_sheet', 'm_power', 'm_cut', 'm_foot'} <= names
        assert sword != siege, names
        result[('sword' if sword else 'siege', first, second)] += 1
    return result


def counts(programs_by_source):
    totals = Counter()
    for (name, _, _), count in programs_by_source.items():
        totals[name] += count
    return totals


traces, rows = ([json.loads(line) for line in Path(p).read_text().splitlines()]
                for p in sys.argv[1:])
assert len(traces) == 4 and [r[0] for r in rows] == [False, True, True, False]
baseline = programs(traces[0][1])
assert len(baseline) == 11
for (setup, entry), row in zip(traces, rows):
    early, late = programs(setup), programs(entry)
    assert early + late == baseline, 'program sources differ'
    assert sum(early.values()) == row[3] and sum(late.values()) == row[8]
    assert counts(early) == ({'sword': 6} if row[0] else {})
    assert counts(late) == ({'siege': 5} if row[0] else {'sword': 6, 'siege': 5})
    print('warm', row[0], 'setup', dict(counts(early)), 'entry', dict(counts(late)))
