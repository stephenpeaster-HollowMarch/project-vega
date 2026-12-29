"""Check launch and request coverage for the isolated shader experiment."""
import gzip
import json
from pathlib import Path
import sys
from split_report import measure


def report(path, size):
    if measure(path):
        raise ValueError('3D deferral would confound this comparison')
    lines = Path(path).read_text().splitlines()
    stats, = [json.loads(line[6:]) for line in lines if line.startswith('BATCH ')]
    if (stats['size'] != size or stats['requests'] <= 0 or stats['submitMs'] < 0
            or stats['matched'] + stats['missed'] != stats['submitted']
            or stats['submitted'] != (stats['requests'] if size else 0)):
        raise ValueError(f'{path}: unexpected shader coverage {stats}')
    print('shader requests, exact matches, misses, submission ms',
          stats['requests'], stats['matched'], stats['missed'], round(stats['submitMs'], 1))
    return stats['requests']


def inventory(list_path, log):
    raw = Path(list_path).read_bytes()
    shaders = json.loads(raw)
    lines = Path(log).read_text().splitlines()
    launch, = [json.loads(l[4:]) for l in lines if l.startswith('CPU [')]
    split, _, _, deploy, frames = launch
    if split or not shaders or 'CPU DONE' not in lines:
        raise ValueError('invalid discovery')
    if any(kind not in (35632, 35633) or not code for kind,code,_ in shaders):
        raise ValueError('unexpected shader entry')
    print('list bytes raw/gzip', len(raw), len(gzip.compress(raw, compresslevel=6)))
    for label, index in [('cabinet', 0), ('deploy', deploy), ('end', -1)]:
        group = [(t,c) for t,c,start in shaders if start <= frames[index][0]]
        print(label, 'requests/unique', len(group), len(set(group)))
    return len(shaders)


if __name__ == '__main__':
    count = inventory(*sys.argv[1:3])
    paths = sys.argv[3:]
    sizes = [0,12,12,0,64,0,0,64]
    if len(paths) != len(sizes):
        raise ValueError('expected eight launches in batch.sh order')
    if {report(p, size) for p, size in zip(paths, sizes)} != {count}:
        raise ValueError('shader request counts changed between launches')
