"""Summarize live opening frame intervals without image readbacks."""
import json
from math import ceil
from pathlib import Path
from statistics import median
import sys

phases = ['menu', 'coin', 'select', 'start', 'unarmed', 'armed', 'arrival', 'wave']
for filename in sys.argv[1:]:
    trace = json.loads(Path(filename).read_text())
    rows = trace['frames']
    order = [phases.index(r[0]) for r in rows]
    if (order != sorted(order) or set(order) != set(range(len(phases)))
            or not any(r[6] > 0 for r in rows) or rows[-1][4] <= trace['prologue'] + 3.5
            or any(len(r) != 10 or r[1] <= 0 or r[3] < 0 for r in rows)):
        raise ValueError(f'{filename}: incomplete opening')
    print(trace['browser'], ['Vega', 'Nyx'][trace['pilot']], 'armed at',
          round(trace['armed'], 2), 'calm until', round(trace['prologue'], 2),
          'pickups', trace['taken'], 'quality steps', sorted({r[7] for r in rows}))
    print('phase frames median_ms p95_ms peak_ms physics_ms render_ms ticks/frame')
    for phase in phases:
        part = [r for r in rows if r[0] == phase]
        intervals = sorted(r[1]/1000 for r in part)
        print(phase, len(part), round(median(intervals), 2),
              intervals[ceil(len(part)*.95)-1], intervals[-1],
              round(median(r[8] for r in part)/1000, 2),
              round(median(r[9] for r in part)/1000, 2),
              round(sum(r[3] for r in part)/len(part), 2))
    names = ['input', 'battle', 'sound', 'events', 'portrait', 'reactions',
             'movement', 'formation', 'capture', 'gunfire']
    if len(trace['sections']) != len(names) or any(t < 0 for t in trace['sections']):
        raise ValueError('invalid opening section timings')
    print('first eight playing ticks, ms',
          {name: round(t/1000, 2) for name, t in zip(names, trace['sections'])})
    print("battle play() ms", trace["battleStartUs"]/1000)
