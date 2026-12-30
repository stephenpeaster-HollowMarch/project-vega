"""Validate complete campaigns and attribute both wave changes in microseconds."""
import json
import sys
from pathlib import Path


def analyze(prefix):
    log = prefix.with_suffix('.log').read_text()
    frames = [json.loads(s) for s in prefix.with_suffix('.jsonl').read_text().splitlines()]
    phases = [json.loads(s[8:]) for s in log.splitlines() if s.startswith('BBPHASE ')]
    gl = [json.loads(s[5:]) for s in log.splitlines() if s.startswith('BBGL ')]
    assert 'BBEND Bridge secured' in log and 'ERROR' not in log
    assert len(frames) == len(phases) == len(gl) and frames[0][1] == 0
    assert 'BBPREP stock ' in log
    events = []
    states = {}
    print(prefix, 'frames', len(frames), 'peak texture MiB', round(max(f[12] for f in frames)/2**20,2))
    print('wave time recruits elapsed gap physics sheets audio canvas sync draw GL upload (ms)')
    for i, (f, p) in enumerate(zip(frames, phases)):
        assert f[0] == p['post'] - phases[0]['post']
        if not i:
            continue
        elapsed = f[0]-frames[i-1][0]
        assert elapsed == sum(f[6:9]) and elapsed > 0 and min(f[6:9]) >= 0
        if f[11]:
            states[round(f[2]*60)] = (f[1], f[3:6], f[14:16])
        if f[1] == frames[i-1][1]:
            continue
        assert f[1] == len(events)+1 and f[16]
        assert 0 <= p['sheets'] <= p['physics'] and p['post']-p['pre'] == f[8]
        events.append((f[1],round(f[2]*60),f[5]))
        costs = [elapsed, f[6], p['physics'], p['sheets'], p['audio'], p['canvas'], f[10], f[8]]
        print(f[1]+1, round(f[2],3), f[5], *(round(v/1000,1) for v in costs),
              round(gl[i].get('compressedTexImage2D',0),1))
        window = [j for j in range(1,len(frames)) if abs(frames[j][2]-f[2])<=4]
        print('  worst within 4 simulation seconds (ms)',
              round(max(frames[j][0]-frames[j-1][0] for j in window)/1000,1))
    assert len(events)==2 and len(states)>1000
    print('Top ten by elapsed ms: frame time elapsed audio sheets')
    for elapsed,i in sorted(((f[0]-frames[i-1][0],i) for i,f in enumerate(frames) if i),reverse=True)[:10]:
        print(i,round(frames[i][2],3), elapsed/1000, phases[i].get('audio',0)/1000,
              phases[i].get('sheets',0)/1000)
    return events, frames[-1][1:6], states, frames


if not 2 <= len(sys.argv) <= 3:
    sys.exit('Supply one or two run prefixes without .log or .jsonl')
runs = [analyze(Path(p)) for p in sys.argv[1:]]
if len(runs)==2:
    a, b = runs
    assert a[:2] == b[:2], 'Transition or victory mismatch'
    common = a[2].keys() & b[2].keys()
    # A browser frame can contain 1–8 ticks. Compare only identical simulation times.
    for wave in range(3):
        shared = [tick for tick in common if a[2][tick][0]==wave]
        assert shared, "No overlapping simulation samples in wave"
        print('wave', wave+1, 'shared simulation ticks',len(shared))
    for tick in common:
        assert a[2][tick]==b[2][tick], tick
    print('Matched simulation samples',len(common))
    for run in runs:
        print('Peak textures by wave MiB',
              *(round(max(f[12] for f in run[3] if f[1]==wave)/2**20,2) for wave in range(3)))
