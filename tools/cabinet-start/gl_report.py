"""Aggregate slow WebGL calls by the post-draw interval containing them."""
from collections import Counter
import json
from pathlib import Path
import sys
from split_report import measure

for name in sys.argv[1:]:
    measure(name)
    lines = Path(name).read_text().splitlines()
    calls, = [json.loads(l[3:]) for l in lines if l.startswith('GL ')]
    trace, = [json.loads(l[4:]) for l in lines if l.startswith('CPU [')]
    _, coin, start, deploy, frames = trace
    if not calls or any(t1 < t0 or t0 < 0 for _, t0, t1 in calls):
        raise ValueError('missing or malformed WebGL trace')
    previous = 0
    for label, i in [('first',0), ('second',1), ('coin',coin),
                     ('start',start), ('deploy',deploy), ('playing',deploy+1)]:
        end = frames[i][0]
        costs = Counter()
        for method, t0, t1 in calls:
            if previous < t1 <= end:
                costs[method] += t1-t0
        print(label, round(end-previous), 'ms, slow calls',
              {k:round(v,1) for k,v in costs.most_common(5)})
        previous = end
