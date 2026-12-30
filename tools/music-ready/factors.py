"""Measure the first 32 simulated seconds, using a common set of pilot checkpoints."""
from pathlib import Path
from statistics import mean
import json
import sys


def p95(values):
    ordered=sorted(values)
    return ordered[int(len(ordered)*.95)]


def trial(path,mode,label=None):
    label=label or mode
    lines=(path/(label+'.log')).read_text().splitlines()
    assert not any('ERROR' in line for line in lines)
    result,=[json.loads(s[9:]) for s in lines if s.startswith('BBRESULT ')]
    assert result['mode']==mode and result['audio'][0]=='running'
    assert result['received']==(13209335 if mode in ('pack','both') else 0)
    assert result['count']==(163 if mode in ('audio','both') else 0)
    slices=[int(s.split()[3])/1000 for s in lines if ' BBSLICE ' in s]
    assert len(slices)==result['count']
    frames=[json.loads(s) for s in (path/(label+'.jsonl')).read_text().splitlines()]
    assert frames[0][0]==0 and frames[-1][2]>=32
    for a,b in zip(frames,frames[1:]):
        assert b[0]-a[0]==sum(b[6:9]) and b[1]==0
    active=[f for f in frames if 0<f[2]<32 and f[11] and f[4] and not f[16]]
    assert len(active)>100
    samples={round(f[2]*60):(f[4],f[5]) for f in active}
    audio=[tuple(s[k] for k in ('name','frames','rate','channels','loop','loopStart','loopEnd'))
           for s in result['starts']]
    assert [s[0] for s in audio][:2]==['menu','battle']
    metrics={'gap':p95(sum(f[6:9]) for f in active)/1000,
             'between':p95(f[6] for f in active)/1000,
             'script':p95(f[7] for f in active)/1000,
             'other':p95(f[7]-f[9]-f[10] for f in active)/1000,
             'draw':p95(f[8] for f in active)/1000,
             'wall_s':next(f[0] for f in frames if f[2]>=32)/1e6}
    print(path.name,label,len(active),' '.join(f'{k}={v:.1f}' for k,v in metrics.items()),
          'slice sum/p95',round(sum(slices),1),p95(slices) if slices else '-')
    return metrics,(result['bytes'],audio),samples


def compare(root):
    reference=None
    states={}
    for sequence in ('1','2'):
        rows={}
        for mode in ('none','audio','pack','both'):
            rows[mode],shape,samples=trial(root/sequence,mode)
            if reference is None: reference=shape
            assert shape==reference
            for tick,values in samples.items():
                assert states.setdefault(tick,values)==values, (sequence,mode,tick)
        for factor,off in [('audio','pack'),('pack','audio')]:
            for key in rows['none']:
                delta=mean([rows[factor][key]-rows['none'][key],rows['both'][key]-rows[off][key]])
                print(sequence,factor,key,'contrast',round(delta,1))
    print('Matched audio, initial bytes and overlapping crowd/squad checkpoints')


if __name__=='__main__':
    compare(Path(sys.argv[1]))
