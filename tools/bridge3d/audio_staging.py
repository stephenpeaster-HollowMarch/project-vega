"""Remove temporary channel arrays from Godot's single-threaded web export."""

COPIES = (
    "audioBuffer.copyToChannel(new Float32Array(subLeft),0,0);"
    "audioBuffer.copyToChannel(new Float32Array(subRight),1,0);"
)
# copyToChannel copies synchronously into the AudioBuffer. A shared WASM
# heap cannot be passed to that API, so keep Godot's copies for that case.
DIRECT = (
    "if(subLeft.buffer instanceof ArrayBuffer){"
    "audioBuffer.copyToChannel(subLeft,0,0);"
    "audioBuffer.copyToChannel(subRight,1,0)"
    "}else{" + COPIES + "}"
)


def direct_channels(engine):
    # Leave unfamiliar exports alone, including ones that already avoid copies.
    if DIRECT in engine or engine.count(COPIES) != 1:
        return engine
    return engine.replace(COPIES, DIRECT)
