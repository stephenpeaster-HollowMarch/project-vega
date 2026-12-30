"""Validate film handoff and compare pairs in both orders."""
import json
from pathlib import Path
from statistics import median
import sys

rows = [json.loads(line) for line in Path(sys.argv[1]).read_text().splitlines()]
assert [r[0] for r in rows] == [False, True, True, False]
print('warm, setup ms, extra draws, links setup/entry, entry ms, worst entry gap ms, adjacent median ms')
for warm, setup, extra, links, same, before, changes, elapsed, first, pos, after, rounds, allies in rows:
    assert same and (extra > 0 if warm else extra == 0)
    assert rounds > 0 and allies == 24 and pos > .03
    assert len(before) == len(after) == 6
    assert min(before + changes + after) > 0 and 0 < elapsed <= sum(changes)
    print(warm, setup/1000, extra, links, first, elapsed/1000, max(changes)/1000,
          round(median(before+after)/1000, 2))
for stock, warm in [(rows[0],rows[1]),(rows[3],rows[2])]:
    print('paired warm minus stock ms: setup, entry, combined',
          *[(warm[i]-stock[i])/1000 for i in (1,7)],
          (warm[1]+warm[7]-stock[1]-stock[7])/1000)
