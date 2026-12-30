"""Produce an optional Web loader for this project's reviewed export only."""
from hashlib import sha256
from pathlib import Path
import sys

# Godot 4.7.2 stable, single-threaded release. Recheck the engine's sample
# ownership and all consumers before accepting any other loader.
REVIEWED = "33c94cb3175f3333b82e2a3be5e8e86f77986f0aa2042b1631f6367a4e5bb6ba"


def optimize(source):
    if sha256(source).hexdigest() != REVIEWED:
        raise ValueError("Unreviewed Web loader, retain stock index.js")
    old = b"getAudioBuffer(){return this._duplicateAudioBuffer()}"
    # Only two call sites, both assigning a fresh source node's buffer.
    # Preserve the original null check and all short-sample behavior.
    new = (b"getAudioBuffer(){return this._audioBuffer&&this._audioBuffer.duration>=10?"
           b"this._audioBuffer:this._duplicateAudioBuffer()}")
    if source.count(old) != 1 or source.count(b"this._source.buffer=this.getSample().getAudioBuffer()") != 2:
        raise ValueError("Unexpected Web Audio sample ownership")
    return source.replace(old, new)


if __name__ == "__main__":
    if len(sys.argv) != 3:
        raise SystemExit("reuse.py ORIGINAL.js NEW.js")
    result = optimize(Path(sys.argv[1]).read_bytes())
    with Path(sys.argv[2]).open("xb") as output:
        output.write(result)
