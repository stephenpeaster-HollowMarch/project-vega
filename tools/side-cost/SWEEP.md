# Frozen blade overlay

Use the disposable compressed bridge stage and prerequisites from README.md.
The export substitutes the original 892c51f shader for the stock path and
loads the working tree shader separately. Do not deploy this diagnostic.

```bash
set -eu
t=tools/side-cost
bash "$t/sweep.sh" "$d"
export CHROMIUM=/usr/bin/chromium
for i in 1 2; do
  CPU_RATE=4 node "$t/run.cjs" "$d/build/web" >"build/sweep$i.log"
done
CPU_RATE=1 node "$t/run.cjs" "$d/build/web" 2 >build/sweep-dpr2.log
python3 "$t/sweep_report.py" build/sweep{1,2,-dpr2}.log
```

Freeze the actual sweep film at six successive points around 1.30–2.20 s,
four rotated repetitions each, with the final point at partial opacity.
The camera is centered and the fixed lunge is 85%. Compare full viewport
bytes for each original and guarded pair inside Godot. The report also
requires a visible overlay and stable hashes within each pause.

Chromium SwiftShader, 270×480 CSS pixels, 4× CPU throttle. Median paired
milliseconds through post-draw and forced readback, excluding decoding.

| Difference | First | Second |
|---|---:|---:|
| Flat opaque minus blank | 3.05 | 2.10 |
| Flat blended minus opaque | −0.30 | 0.50 |
| One sample minus flat blended | 0.30 | 1.05 |
| Half dimensions stock minus blank | 4.60 | 5.30 |
| Full stock minus blank | 11.35 | 10.95 |
| Full stock minus one sample | 6.80 | 6.90 |
| Guarded minus blank | 7.90 | 6.85 |
| Stock minus guarded | 3.55 | 4.25 |

Coverage matters, and the extra reads plus rim math dominate the
single-sample comparison. Blending alone is near timing noise. Controls
change render paths and clipping, so these are directional estimates.
Only the guard ships in the shader change. It preserves source RGB and
sets opacity to zero when the original red smoothstep is exactly zero.
The video uses linear sampling without mipmaps. Above the threshold
all eight neighbors and the body mask use the original expressions.
No physical phone timings are implied.

All 72 paired readbacks matched byte for byte across the three launches.
The separate DPR 2 check with CPU throttle disabled saved 10.95 ms
median paired time. Do not pool it with the throttled launches.
