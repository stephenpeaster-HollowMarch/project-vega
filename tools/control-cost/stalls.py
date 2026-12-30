"""Rank elapsed post-draw intervals. Timings are diagnostic, in microseconds."""
import argparse
import json
from pathlib import Path
from statistics import median

parser = argparse.ArgumentParser()
parser.add_argument('frames', type=Path)
parser.add_argument('log', type=Path)
parser.add_argument('--partial', action='store_true')
args = parser.parse_args()
frames = [json.loads(line) for line in args.frames.read_text().splitlines()]
log = args.log.read_text()
if not frames:
    parser.error('No post-draw samples')
if not args.partial and ('BBEND Bridge secured' not in log or 'ERROR' in log or
                         {f[1] for f in frames} != {0, 1, 2}):
    parser.error('Need a complete victory through all three waves with no errors')

intervals = []
for i in range(1, len(frames)):
    prev = frames[i-1]
    now, wave, t, boss, enemies, squad, gap, script, draw, ticks, sync, n, mem, calls, opened, special, hold = frames[i]
    elapsed = now - prev[0]
    if elapsed <= 0 or elapsed != gap + script + draw or min(gap, script, draw) < 0:
        parser.error(f'Broken time accounting on frame {i}')
    events = []
    if wave != prev[1]: events.append('wave')
    if boss != prev[3]: events.append('boss change')
    if special != prev[15]: events.append('ability change')
    if hold: events.append('hold')
    if opened: events.append('pickup')
    if mem != prev[12]: events.append(f'tex {(mem-prev[12])/1048576:+.2f}MiB')
    parts = {'between':gap, 'draw':draw, 'battle':ticks, 'sync':sync, 'other CPU':script-ticks-sync}
    intervals.append((elapsed,i,wave+1,round(t,2),max(parts,key=parts.get),
                      *[round(v/1000,1) for v in parts.values()],n,enemies,squad,calls,','.join(events)))
if not intervals:
    parser.error('Need two or more frames')
print('Partial' if args.partial else 'Complete', len(frames), 'frames, median ms', round(median(x[0] for x in intervals)/1000,1))
print('ms frame wave time largest between draw battle sync other ticks enemies squad calls events')
for elapsed, *fields in sorted(intervals,reverse=True)[:10]:
    print(round(elapsed/1000,1),*fields)
