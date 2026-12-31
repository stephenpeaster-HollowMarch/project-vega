#!/usr/bin/env python3
"""Little fireworks (Stephen, 147: "phueeewwee and pop!"): three whistles that climb, wobble
and thin out at the top, as long as the rocket climbs (CLIMB in src/jackpot.gd, .72 s), three
pops with a crackle behind, and the turn of the score into the next metal. Own synthesis."""
import numpy as np, subprocess
from scipy.signal import butter, sosfilt
SR = 44100; rng = np.random.default_rng(7); T = lambda d: np.arange(int(d * SR)) / SR
flt = lambda x, k, c: sosfilt(butter(2, c, k, fs=SR, output='sos'), x)
def save(n, y, peak):
    y = y / np.abs(y).max() * peak; k = int(.01 * SR); y[-k:] *= np.linspace(1, 0, k)
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '3', 'assets/audio/%s.ogg' % n], input=y.astype('<f4').tobytes(), check=True); print(n, round(len(y) / SR, 2))
for i, (lo, hi, dip) in enumerate(((820, 2500, .10), (960, 2950, .16), (700, 2150, .07)), 1):
    t = T(.74); u = t / t[-1]
    # Phuee: quickly up. ewwee: a little sag, then up again to the top.
    f = lo + (hi - lo) * (1 - (1 - u) ** 2.1) - (hi - lo) * dip * np.exp(-((u - .58) / .10) ** 2)
    f *= 1 + .012 * np.sin(2 * np.pi * 31 * t) * u; ph = 2 * np.pi * np.cumsum(f) / SR
    y = np.sin(ph) + .22 * np.sin(2 * ph) + .07 * np.sin(3 * ph); air = flt(rng.normal(size=len(t)), 'band', [1800, 6000]) * .35
    y = (y + air * (1.2 - u)) * np.minimum(1, t / .03) * (1 - .55 * u) * np.minimum(1, (t[-1] - t) / .05)
    save('fw_up%d' % i, y, .5)
for i, (lo, n) in enumerate(((150, 9), (190, 13), (125, 17)), 1):
    t = T(.95); f = lo * (.45 + 1.9 * np.exp(-t / .018)); y = 1.0 * np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / .055) + .9 * flt(rng.normal(size=len(t)), 'low', 5200) * np.exp(-t / .022) + .16 * flt(rng.normal(size=len(t)), 'low', 1500) * np.exp(-t / .16)
    for k in range(n):   # the sparks crackle
        at = .10 + .72 * rng.random() ** 1.2; m = int(at * SR); c = T(.022); y[m:m + len(c)] += (flt(rng.normal(size=len(c)), 'high', 2600) * np.exp(-c / .0035) * rng.uniform(.10, .30))[:len(y) - m]
    save('fw_pop%d' % i, np.tanh(1.5 * y), .85)
t = T(1.1); y = np.zeros(len(t))
for k, (at, h) in enumerate(((0, 1108.7), (.07, 1479.98), (.14, 2217.5))):
    m = int(at * SR); c = t[:len(t) - m]; y[m:] += sum(a * np.sin(2 * np.pi * h * r * c) * np.exp(-c / q) for r, a, q in ((1, 1, .30), (2.76, .35, .10), (5.4, .14, .05))) * (.7 + .15 * k)
save('metal_up', y, .7)
