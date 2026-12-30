"""Create a separate opt-in loader for Godot 4.7.2 Web, single-thread release."""
from hashlib import sha256
from pathlib import Path
import sys

STOCK = "33c94cb3175f3333b82e2a3be5e8e86f77986f0aa2042b1631f6367a4e5bb6ba"
DIRECT = "eb5d9598ceec7f77154ace971d0286694e84695bccb79927dd8ab242d67af8d6"


def direct(original):
    if sha256(original).hexdigest() != STOCK:
        raise ValueError("Unreviewed export. Keep the original loader.")
    # The reviewed loader's heapSub returns a non-shared Float32Array.
    # copyToChannel reads it synchronously into the browser-owned buffer.
    candidate = original
    for channel in (b"subLeft", b"subRight"):
        candidate = candidate.replace(
            b"audioBuffer.copyToChannel(new Float32Array(" + channel + b"),",
            b"audioBuffer.copyToChannel(" + channel + b",")
    # Both callers assign to independent source nodes. Preserve the short
    # sample path and keep pitch, gain, offset and stop times per source.
    candidate = candidate.replace(
        b"getAudioBuffer(){return this._duplicateAudioBuffer()}",
        b"getAudioBuffer(){return this._audioBuffer&&this._audioBuffer.duration>=10?"
        b"this._audioBuffer:this._duplicateAudioBuffer()}")
    if sha256(candidate).hexdigest() != DIRECT:
        raise ValueError("Unexpected loader result. Keep the original loader.")
    return candidate


if __name__ == '__main__':
    result = direct(Path(sys.argv[1]).read_bytes())
    with Path(sys.argv[2]).open('xb') as file:
        file.write(result)
