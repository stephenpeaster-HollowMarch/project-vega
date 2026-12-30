"""Validate two complete routes plus cold movement pairs. Inputs stay local."""
import json
import sys
from pathlib import Path
from statistics import mean

root = Path(sys.argv[1])


def result(name):
    lines = (root/f'wave-{name}.log').read_text().splitlines()
    assert not any('ERROR' in line for line in lines)
    data, = [json.loads(s[9:]) for s in lines if s.startswith('BBRESULT ')]
    return lines, data


def campaign(name):
    lines, data = result(name)
    assert any(s.endswith('BBEND Bridge secured') for s in lines)
    frames = [json.loads(s) for s in (root/f'wave-{name}.jsonl').read_text().splitlines()]
    assert frames[0][1]==0 and frames[-1][1]==2 and frames[-1][2]>280
    events = []
    total = 0
    for wave in (1,2):
        records = {}
        for line in lines:
            fields = line.split()
            if len(fields)>=3 and fields[2]==str(wave) and fields[1] in ('BBGATE','BBFETCH','BBCOPY','BBWAVE','BBDONE'):
                assert fields[1] not in records
                records[fields[1]] = (int(fields[0]), fields[3:])
        gate, flag = records['BBGATE']
        fetched, size = records['BBFETCH']
        copy, duration = records['BBCOPY']
        built, times = records['BBWAVE']
        done, _ = records['BBDONE']
        assert flag == [str(name=='normal').lower()]
        assert (fetched<gate if name=='normal' else fetched>gate)
        assert max(fetched,gate)<=copy<=built<=done
        total += int(size[0])
        index, = [i for i in range(1,len(frames)) if frames[i-1][1]<wave==frames[i][1]]
        entry = frames[index]
        assert entry[16]
        resumed = next(f for f in frames[index:] if f[2] != entry[2])
        held_ms = (resumed[0]-entry[0])/1000
        if name == 'late':
            # First and last sampled frames need not coincide with the JS gate.
            assert held_ms >= fetched-gate-500
        print('simulation stationary at entry ms', round(held_ms))
        events.append((wave,round(entry[2]*60),entry[5]))
        print(name, wave+1, 'fetch relative to gate ms', fetched-gate,
              'copy',round(float(duration[0]),2),'mount/model/sheet',*[int(t)/1000 for t in times],
              'gate to done',done-gate)
    print('sampled texture peaks MiB',*[round(max(f[12] for f in frames if f[1]==w)/2**20,2)
                                          for w in range(3)])
    return data['bytes'],total,events,frames[-1][1:6]


early, late = map(campaign,['normal','late'])
assert early == late
print('matching wave entries and victory',early)
pairs = []
for variant in ['stock','split']:
    trials = [result(variant+str(i))[1] for i in (1,2)]
    assert trials[0]['bytes']==trials[1]['bytes']
    times = [round(r['marks']['moved']) for r in trials]
    pairs.append((trials[0]['bytes'],mean(times)))
    print(variant, 'bytes',pairs[-1][0],'movement ms',*times)
assert pairs[1][0]==early[0]<pairs[0][0]
print('mean movement gain ms',pairs[0][1]-pairs[1][1])
