"""Check the three independent wave routes and separate cold-load trials."""
import json
from pathlib import Path
import sys

root = Path(sys.argv[1])


def records(run, name):
    lines = (root / f'road-{run}.log').read_text().splitlines()
    assert lines[-1] == 'CPU DONE' and not any('ERROR' in s or 'FAIL' in s for s in lines)
    prefix = f'CPU {name} '
    return [json.loads(line[len(prefix):]) for line in lines if line.startswith(prefix)]


def mib(value):
    return round(value / 2**20, 2)


waves = []
for wave in range(3):
    (index, peak, meshes), = records(wave, 'wave')
    assert index == wave and min(peak) > 0 and min(meshes.values()) > 0
    stages = records(wave, 'stage')
    assert [s[0] for s in stages] == ['initial', 'bridge', 'end']
    assert all(a >= b for a, b in zip(peak, stages[-1][1]))
    print(wave + 1, [(label, list(map(mib, memory))) for label, memory, _ in stages],
          'peak', list(map(mib, peak)))
    waves.append(stages[-1][2])
    if wave == 0:
        print(meshes)
        print('train', meshes['train_loco'] + meshes['train_wagon'],
              'wall iron', 5*meshes['wall_pylon'] + 4*meshes['wall_box'],
              'roller capacity', meshes['drum'] + meshes['caps'])

common = set.intersection(*(set(w) for w in waves))
assert {'march2.png', 'march3.png', 'drum_skin.jpg', 'wall_glass.jpg'} <= common
print('common', len(common))
for name in sorted(common):
    assert all(w[name] == waves[0][name] for w in waves)
    print(name, *waves[0][name])
for i, wave in enumerate(waves):
    print('additional', i+1, sorted(set(wave)-common))

first, second = (records(run, 'cold') for run in (3, 'repeat'))
assert len(first) == len(second) == 12
for (name, us, size), (other, again, size2) in zip(first, second):
    assert name == other and size == size2 and size > 0
    print(name, mib(size), 'MiB', us/1000, again/1000, 'ms')
