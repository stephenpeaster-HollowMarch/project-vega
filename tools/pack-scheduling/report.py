"""Verify the first transition and report scheduling tradeoffs."""
import json
import sys
from pathlib import Path


def trial(root, label, checkpoints):
    lines = (root / (label + '.log')).read_text().splitlines()
    assert not any('ERROR' in line for line in lines)
    result, = [json.loads(s[9:]) for s in lines if s.startswith('BBRESULT ')]
    assert result['variant'] == label.rstrip('0123456789') and result['audio'][0] == 'running'
    frames = [json.loads(s) for s in (root / (label + '.jsonl')).read_text().splitlines()]
    for prev, frame in zip(frames, frames[1:]):
        assert frame[0] - prev[0] == sum(frame[6:9]) > 0
    first = next(i for i,f in enumerate(frames) if f[1] == 1)
    entry = frames[first]
    resume = next(i for i in range(first,len(frames)) if frames[i][2] > entry[2])
    assert entry[16] and len(frames) - first >= 10
    assert all(f[5] == entry[5] for f in frames[first:resume])
    assert sum(' BBSLICE ' in s for s in lines) == 163
    assert [int(s.split()[3]) for s in lines if ' BBSTEP 1 ' in s] == [0,1,2]
    start, = [float(s.split()[2]) for s in lines if ' BBBEGIN ' in s]
    target = 10 if label.startswith(('delay','inflate','warm','cold')) else 0
    assert target <= start < target + .2
    def stamp(prefix):
        t, = [int(s.split()[0]) for s in lines if s.split(' ',1)[1].startswith(prefix)]
        return t
    lead = stamp('BBGATE 1 ') - stamp('BBFETCH 1 13209335')
    if label.startswith('warm'):
        assert stamp('BBCOPY 1 ') < stamp('BBGATE 1 false') and lead > 0
    else:
        assert abs(lead) < 50 or ('BBGATE 1 true' in '\n'.join(lines)) == (lead > 0)
    combat = [f for f in frames[:first] if f[11] and not f[16] and (f[3] or f[4])]
    for f in combat:
        tick = round(f[2]*60)
        assert checkpoints.setdefault(tick, f[3:6]) == f[3:6], (label,tick)
    def p95(until):
        gaps = sorted(sum(f[6:9])/1000 for f in combat if f[2] < until)
        return gaps[int(.95*len(gaps))]
    print(label, 'start', round(start,2), 'lead s', lead/1000,
          'p95 ms (10/30/full)', p95(10), p95(30), p95(float('inf')),
          'worst hold ms', max(sum(f[6:9]) for f in frames[first:resume])/1000,
          'resume ms', (frames[resume][0]-frames[first-1][0])/1000)
    audio = [tuple(s[k] for k in ('name','frames','rate','channels','loop','loopStart','loopEnd'))
             for s in result['starts']]
    assert audio and [s[0] for s in audio] == [s.split()[2] for s in lines if ' BBTRACK ' in s]
    return result['bytes'], round(entry[2]*60), entry[5], audio


if __name__ == '__main__':
    states = {}
    reference = None
    for name in ('delay1','slice1','slice2','delay2'):
        shape = trial(Path(sys.argv[1]), name, states)
        if reference is None:
            reference = shape
        assert reference == shape
