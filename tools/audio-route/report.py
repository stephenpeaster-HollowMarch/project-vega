"""Validate source ownership and playback state before reporting wall-clock gaps."""
import json
from pathlib import Path
import sys


def read(path, direct):
    lines = path.read_text().splitlines()
    assert lines.count('CPU DONE') == 1
    assert not any('ERROR' in line or 'FAIL' in line for line in lines)
    state = dict(json.loads(line[10:]) for line in lines if line.startswith('CPU state '))
    route, = [json.loads(line[10:]) for line in lines if line.startswith('CPU route ')]
    marks = route['marks']
    starts = route['starts']
    assert list(marks) == ['setup', 'coin', 'button', 'deploy', 'tick', 'draw',
                           'uncovered', 'battle', 'paused', 'slow', 'normal',
                           'requested', 'overlap', 'boss', 'silent', 'restart']
    assert set(state) == set(marks) - {'setup'}
    # Long sources include the arcade hall bed. Ignore short sound effects.
    assert len(starts) == 5
    assert len(set(s['id'] for s in starts[:4])) == 4
    assert starts[2]['frames'] == starts[4]['frames']
    assert (starts[2]['id'] == starts[4]['id']) == direct
    assert state['coin']['menu'][0] and state['tick']['battle'][0]
    assert state['battle'] == state['paused'] == state['normal'] == state['restart']
    level = state['battle']['battle'][1]
    assert -60 < level <= 0 and state['battle']['battle'] == [True, level, 1]
    assert state['slow']['battle'] == [True, level-9, .34]
    assert abs(marks['slow'][1][2] - .34) < .0001
    assert marks['normal'][1][2] == marks['paused'][1][2] == 1
    assert state['overlap']['battle'] == [True, level-18, 1]
    assert state['overlap']['boss'] == [True, -32, 1]
    assert state['boss']['boss'] == [True, level, 1] and not state['boss']['battle'][0]
    assert not any(v[0] for v in state['silent'].values())
    assert marks['restart'][1][-1] == 1
    def at(tag):
        return marks[tag][0]
    metrics = [at('uncovered')-at('coin'), at('uncovered')-at('button'),
               starts[2]['at']-at('deploy'), at('draw')-at('deploy'),
               starts[3]['at']-at('normal'), starts[4]['at']-at('silent')]
    assert min(metrics) >= 0
    print(path.stem, *(round(x, 1) for x in metrics))
    return [s['frames'] for s in starts], state


if __name__ == '__main__':
    print('trial coin-visible button-visible deploy-source deploy-draw boss-source restart-source (ms)')
    results = [read(Path(sys.argv[1])/(trial+'.log'), trial.startswith('direct'))
               for trial in ('stock1', 'direct1', 'direct2', 'stock2')]
    assert all(result == results[0] for result in results)
