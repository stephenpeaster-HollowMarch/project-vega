"""Check load order, upload count and bar geometry before reporting medians."""
from collections import defaultdict
import json
from pathlib import Path
from statistics import median
import sys

rows = iter(json.loads(line) for line in Path(sys.argv[1]).read_text().splitlines())
sizes = {'stance': [440,848], 'run': [2048,2960]}
loads, bars = defaultdict(list), defaultdict(list)
for early in [False,True,True,False]:
    for title in ([True,False] if early else [False]):
        for key,size in sizes.items():
            name,pre,at_title,cached,cpu,draw,delta,events = next(rows)
            assert (name,pre,at_title,cached) == (key,early,title,early and not title)
            calls = [e[1:] for e in events if e[0]=='texImage2D']
            assert calls == ([] if cached else [size]), calls
            assert draw >= cpu >= 0
            if cached:
                assert delta == 0
            else:
                assert delta > 0
            loads[key,'cached' if cached else 'title' if title else 'lazy'].append((cpu/1000, draw/1000, delta/2**20))
    for expected in [0,6,24,24,6,0]:
        tag,n,frames = next(rows)
        assert (tag,n,len(frames)) == ('bars',expected,12)
        for cpu,gap,visible,calls,tri in frames:
            assert (visible,calls) == (n,int(n>0))
            # Empty frames can retain the prior primitive counter in Godot.
            if calls:
                assert tri == 2*n
            bars[n].append((cpu/1000,gap/1000))
assert next(rows,None) is None
for key,group in [*loads.items(),*bars.items()]:
    print(key,len(group),*[round(median(col),3) for col in zip(*group)])
