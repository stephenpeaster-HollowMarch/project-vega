#!/usr/bin/env python3
"""Every boss has a song of its own (Stephen, December 31, 150). As with level 3, the boss of a level
gets the song of his road, turned into a fight: faster at the same pitch, distorted, big drums. One clear
difference each (Muse, 743), so three seconds are enough to know who it is:
ironboss.ogg   the Dreadnought, from CHIPTUNE: a steel hammer on two and four, a low engine below.
queenboss.ogg  the Hive Queen, from SWARM: the music flutters like wings, a high string trembles, a rattle runs."""
import numpy as np, subprocess, sys
from scipy.signal import butter, sosfiltfilt, sosfilt, resample_poly
SR = 44100; H = 'music/'; rng = np.random.default_rng(5)
def rd(p, extra=()): return np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', p, *extra, '-ac', '2', '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True, check=True).stdout, '<f4').reshape(-1, 2).astype(float)
def f(kind, c, y, n=2): return sosfiltfilt(butter(n, c, kind, fs=SR, output='sos'), y, axis=0)
def drive(y, g): u = resample_poly(y, 4, 1, axis=0); u = np.tanh(g * u + .18) - np.tanh(.18); return resample_poly(u, 1, 4, axis=0)[:len(y)]
def save(y, name, lufs):
    y.astype('<f4').tofile('/tmp/rv.f32'); a = ['ffmpeg', '-hide_banner', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', '/tmp/rv.f32']; t = subprocess.run(a + ['-af', 'ebur128', '-f', 'null', '-'], capture_output=True, text=True).stderr; now = float(t[t.rindex('I:') + 2:].split()[0])
    subprocess.run(a + ['-v', 'error', '-af', f'volume={lufs - now}dB,alimiter=limit=0.89', '-c:a', 'libvorbis', '-q:a', '3', H + name], check=True); print(name, round(len(y) / SR, 3), 's, was', now, 'LUFS')
T = lambda d: np.arange(int(d * SR)) / SR
def add(z, x, at, g, pan=0.0):
    i = int(at * SR); x = x[:max(0, len(z) - i)]
    if len(x): z[i:i + len(x)] += x[:, None] * g * np.array([1 - max(0, pan), 1 + min(0, pan)])
u = T(.34); kick = np.sin(2 * np.pi * (48 * u + 9 * (1 - np.exp(-u * 38)))) * np.exp(-u / .11) * np.minimum(1, u / .002) + .25 * rng.normal(size=len(u)) * np.exp(-u / .008)
def base(src, bpm, first, k):
    q = rd(src, ('-af', f'atempo={k}')); low, top = f('low', 170, q), None; top = q - low; p = np.abs(q).max()
    e = np.sqrt(f('low', 30, top.mean(1) ** 2).clip(1e-9)); slow = np.sqrt(f('low', 2.5, top.mean(1) ** 2).clip(1e-9)); hit = np.clip(e / slow, .6, 2.4)[:, None] ** .6
    return q, low / p, top / p, hit, p, 60 / (bpm * k), first / k
def dreadnought():
    q, low, top, hit, p, step, at = base('assets/audio/m_battle.ogg', 137.525, .193, 1.07)
    z = low * 1.15 + top * hit * .72 + drive(f('band', [200, 4200], q) / p, 5.5) * .30
    v = T(.55); steel = sum(a * np.sin(2 * np.pi * h * v + n) * np.exp(-v / d) for n, (h, a, d) in enumerate(((311, 1, .10), (523, .8, .13), (842, .7, .09), (1390, .55, .07), (2310, .4, .05), (3720, .25, .03)))) * .45 + rng.normal(size=len(v)) * np.exp(-v / .012) * .5
    w = T(step * 4); engine = np.tanh(3 * (np.sin(2 * np.pi * 41.2 * w) + .5 * np.sin(2 * np.pi * 82.6 * w + .6))) * (.55 + .45 * np.cos(2 * np.pi * w / step)) * np.minimum(1, w / .01) * np.minimum(1, (w[-1] - w) / .01)
    n = 0
    while at + n * step < len(z) / SR:
        add(z, kick, at + n * step, .60 if n % 4 == 0 else .38)
        if n % 2 == 1: add(z, steel, at + n * step, .30, .25 if n % 4 == 1 else -.25)
        if n % 4 == 0: add(z, engine, at + n * step, .13)
        n += 1
    save(np.tanh(1.15 * z), 'ironboss.ogg', -13.0); return 58.9787 / 1.07
def queen():
    q, low, top, hit, p, step, at = base('music/swarm.ogg', 164.030, .197, 1.06)
    t = np.arange(len(q)) / SR; wing = .5 + .5 * np.sin(2 * np.pi * (t - at) / (step / 4)); deep = .30 + .30 * np.clip(np.sin(2 * np.pi * (t - at) / (step * 8)), 0, 1)   # sixteen beats of the wing in a bar, stronger and weaker
    z = low * 1.2 + top * hit * .72 * (1 - deep * (1 - wing))[:, None] + drive(f('band', [260, 5200], q) / p, 5.0) * .26 * (.45 + .55 * wing)[:, None]
    # A trembling string: the loudest note of each half bar, two octaves up, thin.
    x = f('band', [180, 1200], q).mean(1); L = int(step * 2 * SR); s = np.zeros(len(q)); ph = 0.0
    for k in range(int(at * SR), len(q) - L, L):
        X = np.abs(np.fft.rfft(x[k:k + L] * np.hanning(L), 4 * L)); h = np.argmax(X) * SR / (4 * L); h = h * 2 if h < 500 else h; v = np.arange(L) / SR; a = h * (1 + .006 * np.sin(2 * np.pi * 7 * v)); c = ph + 2 * np.pi * np.cumsum(a) / SR; ph = c[-1]
        s[k:k + L] += (np.sin(c) + .5 * np.sin(2 * c) + .3 * np.sin(3 * c)) * (.45 + .55 * np.abs(np.sin(np.pi * v / (step / 4)))) * np.minimum(1, v / .02) * np.minimum(1, (v[-1] - v) / .02)
    z += (f('band', [700, 5000], s) * .085)[:, None] * np.array([.8, 1.0])
    r = T(.06); rattle = sosfilt(butter(2, 5200, 'high', fs=SR, output='sos'), rng.normal(size=len(r))) * np.exp(-r / .014); n = 0
    while at + n * step < len(z) / SR:
        add(z, kick, at + n * step, .56 if n % 4 == 0 else .36)
        for m in range(4): add(z, rattle, at + (n + m / 4) * step, (.15, .06, .10, .06)[m] * (1.5 if (n * 4 + m) % 16 in (3, 6, 11, 14) else 1), .5 if m % 2 else -.5)
        n += 1
    save(np.tanh(1.15 * z), 'queenboss.ogg', -13.0); return 79.4122 / 1.06
print('loops from %.4f' % dreadnought(), 'and %.4f' % queen())
