"""Compare the live cabinet with its selected idle playing and held."""
from pathlib import Path
from statistics import median
import sys


def report(path, first):
    import json
    lines = Path(path).read_text().splitlines()
    if lines.count("CPU DONE") != 1 or any("ERROR" in line or "CPU FAIL" in line for line in lines):
        raise ValueError(f"Failed or incomplete run: {path}")

    def rows(label):
        prefix = f"CPU {label} "
        return [json.loads(s[len(prefix):]) for s in lines if s.startswith(prefix)]

    opens, samples = rows("open"), rows("sample")
    if [v[0] for v in opens] != [first, 1-first] or len(samples) != 4:
        raise ValueError(f"Unexpected order: {path}")
    for slot, (hero, play, draw, alive) in enumerate(opens):
        if not 0 < play <= draw <= alive:
            raise ValueError("Invalid startup timing")
        print(("Vega", "Nyx")[hero], ("initial", "swap")[slot],
              "play / first draw / eligible ms", *(round(v, 1) for v in (play, draw, alive)))
        pair = {}
        for i, (pilot, held, uploads, advances, wraps, covered, gaps) in enumerate(samples[2*slot:2*slot+2]):
            if pilot != hero or held != (slot != i) or len(gaps) != 36 or min(gaps) <= 0:
                raise ValueError("Invalid sample sequence")
            if held and (uploads or advances or wraps or covered):
                raise ValueError("Held control changed")
            if not held and (not advances or not uploads):
                raise ValueError("Missing playback or texture updates")
            pair[held] = median(gaps)
            print("held" if held else "running", "p50/p95/max ms",
                  *(round(v, 1) for v in (median(gaps), sorted(gaps)[-2], max(gaps))),
                  "uploads/advances/wraps/covered", uploads, advances, wraps, covered)
        print("median difference ms", round(pair[False]-pair[True], 1))


if __name__ == "__main__":
    if len(sys.argv) != 3:
        raise SystemExit("report.py VEGA_FIRST.log NYX_FIRST.log")
    for first, path in enumerate(sys.argv[1:]):
        report(path, first)
