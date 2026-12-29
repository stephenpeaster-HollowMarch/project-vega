"""Summarize live opening frame intervals without image readbacks."""
import json
from math import ceil
from pathlib import Path
from statistics import median
import sys

phases = ['menu', 'coin', 'select', 'start', 'unarmed', 'armed', 'arrival', 'wave']
paired = sys.argv[1:2] == ['--audio']
results = {}
for filename in sys.argv[2 if paired else 1:]:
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
    if 'audio' in trace:
        policy, cost, states, draw, playing, position = trace['audio']
        if (policy not in ('default', 'register') or draw <= 0 or not playing
                or states != [False, policy == 'register', True]
                or position <= 0 or trace['battleStartUs'] < 0 or cost < 0 or (cost > 0) != (policy == 'register')):
            raise ValueError(f'{filename}: unexpected registration or playback state')
        first = order.index(phases.index('unarmed'))
        print(policy, 'registration ms', cost/1000, 'playhead s', round(position, 2),
              'first draw ms', round(draw, 2), 'through first unarmed frame ms',
              round(draw + sum(r[1] for r in rows[:first+1])/1000, 2),
              'first unarmed interval ms', rows[first][1]/1000,
              'first unarmed physics ms', rows[first][8]/1000)

        if paired:
            key = trace['pilot'], policy
            if key in results:
                raise ValueError(f'duplicate run {key}')
            results[key] = (trace['browser'], trace['armed'], trace['prologue'],
                            trace['taken'], sorted({r[7] for r in rows})), cost + trace['battleStartUs']

if paired:
    if set(results) != {(p, mode) for p in (0, 1) for mode in ('default', 'register')}:
        raise ValueError('expected both audio policies for both pilots')
    for pilot, name in enumerate(('Vega', 'Nyx')):
        base, play = results[pilot, 'default']
        check, combined = results[pilot, 'register']
        if base != check:
            raise ValueError(f'{name}: differing browser, pickup, timing or quality state')
        print(name, 'registration + play() change ms', (combined-play)/1000)
