"""Summarize repeated Web weapon probes without treating readback as GPU time."""
from pathlib import Path
from statistics import median
import json
import sys

CASES = ("plain", "fire", "lightning", "rockets")


def read(path):
    lines = Path(path).read_text().splitlines()
    if lines.count("CPU DONE") != 1 or any("ERROR" in s or "CPU FAIL" in s for s in lines):
        raise ValueError(f"Failed or incomplete run: {path}")

    def rows(label):
        prefix = f"CPU {label} "
        return [json.loads(s[len(prefix):]) for s in lines if s.startswith(prefix)]

    counts, = rows("fixture")
    pixels, = rows("pixels")
    blocks = rows("block")
    if counts != [2, 2048, 24, 2, 20, True] or len(blocks) != 16:
        raise ValueError(f"Unexpected Wave 3 fixture or block count: {path}")
    if set(pixels) != set(CASES) or len(set(pixels.values())) != 4:
        raise ValueError(f"Expected four distinct frames: {path}")
    for block in blocks:
        if set(block) != set(CASES):
            raise ValueError(f"Missing weapon in {path}")
        for case, values in block.items():
            sync, draw, total, lights = values
            if sync <= 0 or draw < 0 or total < sync + draw or lights != blocks[0][case][3]:
                raise ValueError(f"Invalid timing or lamp count in {path}")
    return pixels, blocks


def report(paths):
    if not paths:
        raise ValueError("Supply browser logs")
    reference = None
    for path in paths:
        pixels, blocks = read(path)
        if reference and pixels != reference:
            raise ValueError(f"Frame hashes differ: {path}")
        reference = pixels
        print(path, "lights / setup ms / arms ms / total ms / paired total delta vs plain / MAD")
        for case in CASES:
            delta = [(b[case][2] - b["plain"][2]) / 1000 for b in blocks]
            center = median(delta)
            mad = median(abs(v-center) for v in delta)
            times = [median(b[case][i] for b in blocks) / 1000 for i in range(3)]
            print(case, blocks[0][case][3], *(round(x, 3) for x in (*times, center, mad)))
        for case in ("fire", "rockets"):
            delta = [b["lightning"][1] - b[case][1] for b in blocks]
            print("lightning vs", case, "draw delta us", median(delta),
                  "slower blocks", sum(d > 0 for d in delta))


if __name__ == "__main__":
    report(sys.argv[1:])
