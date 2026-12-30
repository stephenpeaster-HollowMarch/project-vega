"""Compare first bound moving frame with adjacent combat frame intervals."""
import json
from pathlib import Path
from statistics import median
import sys

keys = 'rise2 guard march chop sweep charge wait lift drop shatter'.split()
rows = [json.loads(line) for line in Path(sys.argv[1]).read_text().splitlines()]
assert [row[0] for row in rows] == keys + keys[::-1]
print('film | forward and reverse: ready ms, frames, worst gap ms, adjacent median ms, squad rounds')
for i, key in enumerate(keys):
    out = []
    for name, before, switch, after, elapsed, position, rounds, allies in (rows[i], rows[-1-i]):
        assert name == key and len(before) == len(after) == 6
        assert switch and min(before + switch + after) > 0 and position > .03
        assert 0 < elapsed <= sum(switch) and rounds > 0 and allies == 24
        out.append((round(elapsed/1000), len(switch), round(max(switch)/1000),
                    round(median(before + after)/1000), rounds))
    print(key, *out)
