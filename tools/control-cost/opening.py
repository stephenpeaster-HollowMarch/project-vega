"""Check first active interval attribution and compare identical opening routes."""
import json
import sys
from pathlib import Path


def report(prefix):
    frames = [json.loads(s) for s in prefix.with_suffix('.jsonl').read_text().splitlines()]
    log = prefix.with_suffix('.log').read_text()
    assert 'ERROR' not in log and 'BBSTATE running' in log and 'BBMARK playing' in log
    phases = [json.loads(s[8:]) for s in log.splitlines() if s.startswith('BBPHASE ')]
    gl = [json.loads(s[5:]) for s in log.splitlines() if s.startswith('BBGL ')]
    assert len(frames) == len(phases) == len(gl) >= 8
    prep, = [s.split() for s in log.splitlines() if ' BBPREP ' in s]
    battle, = [s.split() for s in log.splitlines() if ' BBTRACK battle ' in s]
    assert prep[2] in ('stock', 'stream', 'register')
    marks = {s.split()[2]:int(s.split()[0]) for s in log.splitlines() if ' BBMARK ' in s}
    phase = phases[1]
    frame = frames[1]
    assert frame[11] == 8 and abs(frame[2]-8/60) < .001
    assert phase['post']-phases[0]['post'] == frame[0] == sum(frame[6:9])
    assert phase['post']-phase['pre'] == frame[8]
    assert 0 <= int(battle[3]) <= phase['audio'] <= phase['physics']
    values = [int(prep[3]), int(battle[3]), phase['audio'], phase['physics'],
              frame[7]-frame[9]-frame[10]-phase['audio'], frame[8],
              frame[6], frame[0], frames[7][0]]
    print(prefix, prep[2], *(round(v/1000,1) for v in values),
          marks['playing']-marks['coin-ready'], round(gl[1].get('getShaderParameter',0),1))
    if ' BBCLOCK ' in log or ' BBBUFFER ' in log:
        start, = [float(s.split()[2]) for s in log.splitlines() if ' BBCLOCK ' in s]
        counts = [(float(t), int(n), int(m)) for line in log.splitlines()
                  if ' BBBUFFER ' in line for t,n,m in [line.split()[2:]] if float(t)>=start]
        assert len(counts)>=2
        for (t,n,m), (tt,nn,mm) in zip(counts, counts[1:]):
            assert tt>t and nn-n==256 and 0<=mm-m<=256
        print(' after play, missing worklet blocks',counts[-1][2]-counts[0][2],
              'of',counts[-1][1]-counts[0][1])
    return [(f[1:6],f[11],f[14:]) for f in frames[:8]]


print('run mode prep play listen physics residual draw gap interval through7 coinToPlay shaderQuery (ms)')
routes = [report(Path(name)) for name in sys.argv[1:]]
assert routes and all(route == routes[0] for route in routes)
