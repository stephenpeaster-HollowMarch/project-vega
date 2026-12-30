"""Generate disposable startup probes for the reviewed single-thread loader."""
from pathlib import Path
import sys
from reuse import optimize


def loader(source, mode):
    shared = optimize(source)  # checks the exact reviewed loader first
    if mode not in ('stock', 'reuse', 'direct'):
        raise ValueError(mode)
    js = (source if mode == 'stock' else shared).decode()
    if mode == 'direct':
        # heapSub returns a Float32Array view, copyToChannel synchronously
        # copies it. No WebAssembly memory reference survives registration.
        for name in ('subLeft', 'subRight'):
            old = f'audioBuffer.copyToChannel(new Float32Array({name}),'
            assert js.count(old) == 1
            js = js.replace(old, f'audioBuffer.copyToChannel({name},')
    return js


def instrument(source, mode):
    js = loader(source, mode)
    for start, end, label in (
        ('function _godot_audio_sample_register_stream(', 'function _godot_audio_sample_set_finished_callback(', 'register'),
        ('getAudioBuffer(){', '}', 'buffer'),
    ):
        a = js.index('{', js.index(start)) + 1
        z = js.index(end, a) - (end != '}')
        assert js[z] == '}'
        js = (js[:a] + 'const began=performance.now();try{' + js[a:z] +
              '}finally{window.loopTrace.phase("' + label + '",began,performance.now())}' + js[z:])
    return js


if __name__ == '__main__':
    source = Path(sys.argv[1]).read_bytes()
    for mode in ('stock', 'reuse', 'direct'):
        with (Path(sys.argv[2]) / (mode + '.js')).open('x') as f:
            f.write(instrument(source, mode))
