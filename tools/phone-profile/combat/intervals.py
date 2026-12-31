"""Clip animation callbacks to each marked sample on its renderer thread."""
import json
from pathlib import Path
import sys

events = json.loads(Path(sys.argv[1]).read_text())['traceEvents']
markers = {}
callbacks = {}
for event in events:
    name = event['name']
    key = event['pid'], event['tid']
    if name.startswith(('pose-start-', 'pose-end-')):
        assert name not in markers
        markers[name] = (key, event['ts'])
    elif name == 'FireAnimationFrame' and event['ph'] == 'X':
        callbacks.setdefault(key, []).append((event['ts'], event['ts'] + event['dur']))

assert markers and len(markers)%2 == 0
print('sample, marked ms, callback union ms, longest interval outside callbacks ms')
for i in range(len(markers)//2):
    thread, start = markers[f'pose-start-{i}']
    end_thread, end = markers[f'pose-end-{i}']
    assert thread == end_thread and start <= end
    cursor = start
    covered = longest = 0
    for left, right in sorted(callbacks[thread]):
        if left >= end or right <= cursor:
            continue
        longest = max(longest, left-cursor)
        covered += min(end, right)-max(left, cursor)
        cursor = min(end, right)
    longest = max(longest, end-cursor)
    print(i, *(round(t/1000, 2) for t in (end-start, covered, longest)))
