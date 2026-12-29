"""Summarize main-thread WebGL timings. No GPU completion is implied."""
import json
import sys
from pathlib import Path

for name in sys.argv[1:]:
    lines = Path(name).read_text().splitlines()
    if lines.count("CPU DONE") != 1 or any("FAIL" in l or "ERROR" in l for l in lines):
        raise SystemExit(f"{name}: incomplete or failed run")
    trace = next(json.loads(l[10:]) for l in lines if l.startswith("CPU trace "))
    first = next(float(l[10:]) for l in lines if l.startswith("CPU first "))
    pilot, pickup, _, intervals = trace
    menu = [r[1] / 1000 for r in intervals if r[0] == "menu"]
    coin = [r[1] / 1000 for r in intervals if r[0] == "coin"]
    if not menu or not coin or pickup <= 0:
        raise SystemExit(f"{name}: missing coin or pickup")
    frames = [json.loads(l[7:]) for l in lines if l.startswith("CPU GL ")]
    selected = [f["ms"] for f in frames if f["phase"] == "select"]
    active = [f for f in frames if f["playing"]]
    if not selected or len(active) < 2:
        raise SystemExit(f"{name}: missing selection or deploy frames")
    print(name, f"pilot={pilot} first={first:.1f} menu_total={sum(menu):.1f} menu_max={max(menu):.1f} coin_first={coin[0]:.1f} coin_max={max(coin):.1f} "
          f"select_max={max(selected):.1f} first_two={sum(f['ms'] for f in active[:2]):.1f} ms")
    opening = [r for r in intervals if r[0] == "start"][-1:] + [r for r in intervals if r[0] == "unarmed"][:1]
    if len(opening) != 2:
        raise SystemExit(f"{name}: no first physics interval")
    for f, row in zip(active[:2], opening):
        if "timing" in f:
            parts = f["timing"]
            if not parts or min(parts) < 0 or abs(sum(parts)-f["ms"]) > 0.1 or abs(row[3]-f["time"]) > 0.001:
                raise SystemExit(f"{name}: unpaired animation callbacks or inconsistent timings")
            tail, outside, lead, submit, draw = parts
            print(f"  callback tail={tail:.1f} outside={outside:.1f} lead={lead:.1f} "
                  f"submit={submit:.1f} draw={draw:.1f} (overlapping physics={row[-2]/1000:.1f})")
        stats = dict(f["stats"])
        def cost(*names):
            return sum(stats.get(key, (0, 0))[1] for key in names)
        status = cost("getShaderParameter", "getProgramParameter")
        upload = cost("texImage2D", "texSubImage2D", "pre:texImage2D", "pre:texSubImage2D")
        draws = cost("drawArrays", "drawElements", "drawElementsInstanced", "drawArraysInstanced")
        links = stats.get("linkProgram", (0, 0))[0]
        print(f"  {f['phase']} total={f['ms']:.1f} render={f['render']:.1f} links={links} "
              f"status={status:.1f} upload={upload:.1f} draws={draws:.1f} "
              f"gap={f['gap']:.1f} ({f['gapAt']})")
