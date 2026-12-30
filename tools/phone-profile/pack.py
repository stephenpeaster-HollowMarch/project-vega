"""Locate startup reads in an unencrypted Godot 4.7 v4 pack."""
import bisect
import json
from pathlib import Path
import struct
import sys


def directory(path):
    entries = {}
    with path.open('rb') as f:
        assert f.read(8) == b'GDPC\x04\0\0\0'
        f.seek(24)
        base, table = struct.unpack('<QQ', f.read(16))
        f.seek(table)
        for _ in range(int.from_bytes(f.read(4), 'little')):
            n = int.from_bytes(f.read(4), 'little')
            name = f.read(n).rstrip(b'\0').decode()
            start, size = struct.unpack('<QQ', f.read(16))
            f.read(20)
            if size:
                entries[base+start] = (base+start+size, name)
    return entries


def read_runs(row, files):
    starts = sorted(files)
    spans = []
    for t, pos, length, uploads in row['reads']:
        idx = bisect.bisect_right(starts,pos)-1
        if idx < 0 or length <= 0:
            continue
        start = starts[idx]
        end,name = files[start]
        if pos >= end:
            continue
        if not spans or spans[-1][1] != name:
            spans.append((t,name,uploads))
    assert spans
    return spans


if __name__ == '__main__':
    trace, pack = map(Path, sys.argv[1:])
    files = directory(pack)
    for line in trace.read_text().splitlines():
        row = json.loads(line)
        marks = {m['name']: m for m in row['marks']}
        assert marks['copy']['bytes'] == pack.stat().st_size
        print('warm', row['warm'], 'pack bytes', marks['copy']['bytes'])
        times = {name:m['ms'] for name,m in marks.items()}
        assert times['copy'] < times['main'] < times['ready']
        spans = read_runs(row, files)
        for a,b in [('main','ready'),('ready','stage'),('stage','built'),('built','drawn')]:
            group = [s for s in spans if times[a] <= s[0] < times[b]]
            scripts = [s for s in group if s[1].endswith('.gdc')]
            print(a,b,len(group),'runs',len(scripts),'script runs')
            if a == 'main':
                assert scripts[0][1] == 'src/main.gdc'
                print('first script to ready ms', round(times[b]-scripts[0][0],1))
            if scripts:
                print('first script read after marker', round(scripts[0][0]-times[a],1), scripts[0][1])
            stop = (times[b],None,marks[b]['uploads'])
            gaps = [(y[0]-x[0],x[1],y[2]-x[2]) for x,y in zip(group,group[1:]+[stop])]
            print('gaps after script reads ms', round(sum(ms for ms,n,_ in gaps if n.endswith('.gdc')),1))
            for gap,name,count in sorted(gaps,reverse=True)[:10]:
                print(round(gap,1),count,name)
