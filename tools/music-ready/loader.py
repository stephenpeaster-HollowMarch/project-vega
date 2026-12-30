"""Generate an opt-in copy of the pinned single-thread Godot 4.7.2 Web loader."""
from hashlib import sha256
from pathlib import Path
import sys

REVIEWED = '33c94cb3175f3333b82e2a3be5e8e86f77986f0aa2042b1631f6367a4e5bb6ba'


def prepare(source, paced=False):
    if sha256(source).hexdigest() != REVIEWED:
        raise ValueError('Unreviewed loader. Keep stock.')
    # Both consumers assign a buffer to a new source node. They do not
    # modify its samples. Keep independent nodes and short effect copies.
    old = b'getAudioBuffer(){return this._duplicateAudioBuffer()}'
    if source.count(old) != 1 or source.count(b'this._source.buffer=this.getSample().getAudioBuffer()') != 2:
        raise ValueError('Unexpected buffer ownership')
    js = source.replace(old, b'getAudioBuffer(){return this._audioBuffer&&this._audioBuffer.duration>=10?this._audioBuffer:this._duplicateAudioBuffer()}')
    # copyToChannel already copies synchronously from the non-shared heap.
    for name in (b'subLeft', b'subRight'):
        old = b'audioBuffer.copyToChannel(new Float32Array(' + name + b'),'
        if js.count(old) != 1:
            raise ValueError('Unexpected channel layout')
        js = js.replace(old, b'audioBuffer.copyToChannel(' + name + b',')
    if paced:
        anchor = b'const subLeft=GodotRuntime.heapSub(HEAPF32,framesPtr,framesTotal);'
        assert js.count(anchor)==1
        code=Path(__file__).with_name('pace.js').read_bytes()
        return js.replace(anchor, code+b';'+anchor)+b'\nwindow.bbPaced=true;\n'
    return js + b'\nwindow.bbPrepareMusic = true;\n'


if __name__ == '__main__':
    data = prepare(Path(sys.argv[1]).read_bytes(), '--paced' in sys.argv)
    with Path(sys.argv[2]).open('xb') as out:
        out.write(data)
