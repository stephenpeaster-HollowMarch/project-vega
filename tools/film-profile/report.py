"""Summarize fresh browser logs. All times are end-to-end frame intervals."""
import json
import math
from pathlib import Path
from statistics import median
import sys


def stats(rows):
    ms = sorted(row[0]/1000 for row in rows)
    if not ms or ms[0] <= 0:
        raise ValueError('invalid interval')
    return round(median(ms), 2), ms[math.ceil(.95*len(ms))-1]


def read(path):
    lines = Path(path).read_text().splitlines()
    if lines.count('CPU DONE') != 1 or any('ERROR' in l or 'FAIL' in l for l in lines):
        raise ValueError(f'incomplete run {path}')
    return [json.loads(l[4:]) for l in lines if l.startswith('CPU [')]


def wave(path):
    rows, = read(path)
    if len(rows) != 60 or any(len(r) != 7 or r[2] != 2 or r[4] <= 0 for r in rows):
        raise ValueError('invalid wave load')
    print(path, 'median/p95 ms', stats(rows[10:]), 'last state', rows[-1][1:6])
    return [row[1:6] for row in rows]


def clips(path):
    runs = read(path)
    if [r[:2] for r in runs] != [[0, False], [0, True], [1, True], [1, False]]:
        raise ValueError('missing clip condition')
    for pilot, paused, setup, frames, uploads in runs:
        sample = frames[5:]
        if len(sample) < 5 or frames[-1][2] < 3.9 or setup < 0:
            raise ValueError('short clip')
        duration = sum(r[0] for r in sample)/1e6
        progress = frames[-1][1]-frames[4][1]
        if uploads < 0 or (not paused and not uploads):
            raise ValueError('missing video uploads')
        if (paused and abs(progress) > .05) or (not paused and progress <= 0):
            raise ValueError('unexpected playhead')
        print(['Vega','Nyx'][pilot], 'paused' if paused else 'playing',
              'open ms', setup/1000, 'median/p95 ms', stats(sample),
              'wall/playhead s', round(duration, 2), round(progress, 2),
              'uploads', uploads, 'uploads/s', round(uploads/duration, 2))


def transitions(path, expected_hidden):
    runs = read(path)
    if [r[:2] for r in runs] != [[0,1],[0,2],[1,2],[1,1]]:
        raise ValueError('missing transition')
    for pilot, action, hidden, frames, uploads in runs:
        if (hidden != expected_hidden or len(frames) < 5 or frames[-1][2] < 2.6
                or frames[-1][1] <= frames[0][1] or uploads <= 0):
            raise ValueError('invalid transition playback')
        print(path, ['Vega','Nyx'][pilot], ['','rise','timeout'][action],
              'median/p95 ms', stats(frames), 'uploads/frame', round(uploads/len(frames), 2))


if __name__ == '__main__':
    if sys.argv[1] == '--transition':
        before, after = sys.argv[2:]
        transitions(before, True)
        transitions(after, False)
    else:
        old, new, video = sys.argv[1:]
        if wave(old) != wave(new):
            raise ValueError('different simulation time, squad, enemies or quality')
        clips(video)
