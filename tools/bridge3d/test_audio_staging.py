"""Run with python3 test_audio_staging.py and Node on PATH."""
import subprocess
from audio_staging import COPIES, DIRECT, direct_channels

assert direct_channels(COPIES) == DIRECT
assert direct_channels(DIRECT) == DIRECT
assert direct_channels("unrecognized") == "unrecognized"
assert direct_channels(COPIES * 2) == COPIES * 2

# Check channel order, offsets and lifetime without storing any game audio.
test = """
const assert = require('node:assert/strict')
for (const shared of [false, true]) {
  const memory = new WebAssembly.Memory({initial:1,maximum:2,shared})
  const heap = new Float32Array(memory.buffer)
  heap.set([0.25,-0.5,0.75,1], 13)
  const subLeft = heap.subarray(13,15), subRight = heap.subarray(15,17)
  const channels = []
  const audioBuffer = {
    copyToChannel(src, channel, offset) {
      assert.equal(offset, 0)
      assert.equal(src === (channel ? subRight : subLeft), !shared)
      assert(src.buffer instanceof ArrayBuffer)
      channels[channel] = [...src]
    }
  }
  INSERT
  heap.fill(0)
  assert.deepEqual(channels, [[0.25,-0.5],[0.75,1]])
}
"""
subprocess.run(["node", "-e", test.replace("INSERT", direct_channels(COPIES))], check=True)
print("Channel copy and shared-memory fallback checks passed")
