# Full-fire jet benchmark

From the root with Bash, Git, Python 3, Godot 4.7.2 and Web templates,
Chromium and Node with Playwright installed, run

```bash
set -eu
d=$(bash tools/jet-cost/stage.sh)
export CHROMIUM=/usr/bin/chromium CPU_RATE=4
for i in 1 2; do
  node tools/jet-cost/run.cjs "$d/build/web" >"build/fire$i.log"
done
python3 tools/jet-cost/report.py build/fire{1,2}.log
```

The disposable export uses bad73c1's jet, compressed puff texture, camera
parameters and world projection functions. It fires continuously from a
fixed muzzle at a synthetic group with all twelve hit slots occupied.
Time advances 47 ms between samples and the hit clock wraps every 150 ms.
The production opacity checks determine how many instances survive.

Each sample times eight identical sync calls including the production
sort, with timer reads around the sort. The CPU series excludes drawing
and the overlap estimator. After three warmup steps, rotate the draw
order of a hidden control, the stock jet and a test shader discarding
corners beyond squared radius 0.251 before sampling the atlas. All active
frames must differ from the control and match between shaders.

Estimate projected coverage on a 54×96 grid using the camera-facing
rectangle of each puff, including transparent texels. The average counts
layers per viewport sample and peak counts layers at the busiest sample.
This describes overlap potential without the rest of the scene. It is not
a hardware fragment counter. Draw measurements include post-draw wait
and forced viewport readback. A 4× CPU throttle in Chromium SwiftShader
does not reproduce a phone GPU.

## Results

Two 270×480 runs produced 54–61 instances and 60 matching frame pairs.
Median coverage was 1.67 viewport equivalents, with a median local peak
of 35 layers. Timings below are medians in milliseconds.

| Measurement | Run 1 | Run 2 |
|---|---:|---:|
| CPU sync | 1.862 | 1.950 |
| Sort within sync | 0.294 | 0.294 |
| Paired stock draw minus hidden | 15.65 | 17.65 |
| Paired stock minus discard | −2.60 | 0.10 |

Keep the production shader. The discard test did not consistently
reduce draw time. Retain the full instance count and ordering. A future
test could reduce quad corner coverage before rasterization while
checking UV interpolation and frame hashes.
