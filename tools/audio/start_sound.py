#!/usr/bin/env python3
"""The sound of a chosen belle (Stephen, December 31): six quick chip notes run up,
the last one rings out twice as bright, like an old machine that says "go"."""
import numpy as np, subprocess, sys
SR = 44100; f = lambda m: 440 * 2 ** ((m - 69) / 12)
def chip(m, L, d, duty=.25, vib=0.):
    t = np.arange(int(L * SR)) / SR; ph = np.cumsum(f(m) * (1 + vib * np.sin(2 * np.pi * 7 * t)) / SR) % 1
    return (np.where(ph < duty, 1., -1.) - (2 * duty - 1)) * np.minimum(1, t / .002) * np.exp(-t / d)
y = np.zeros(int(1.25 * SR))
def put(x, at, g):
    k = int(at * SR); e = min(len(y), k + len(x)); y[k:e] += g * x[:e - k]
for i, m in enumerate((69, 73, 76, 81, 85, 88)): put(chip(m, .16, .07), i * .055, .55); put(chip(m - 12, .16, .06, .5), i * .055, .25)
for m, g, d in ((93, .62, .26), (88, .34, .26), (81, .28, .30), (69, .20, .22)): put(chip(m, .85, d, .25 if m > 85 else .5, .006), .33, g)
z = y.copy()
for n, g in ((.11, .30), (.22, .13)): k = int(n * SR); z[k:] += g * y[:-k]
F = np.fft.rfft(z); fr = np.fft.rfftfreq(len(z), 1 / SR); z = np.fft.irfft(F / (1 + (fr / 7000) ** 4) ** .5, len(z)); n = int(.06 * SR); z[-n:] *= np.linspace(1, 0, n); z *= .8 / np.abs(z).max()
subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '4', sys.argv[1]], input=z.astype('<f4').tobytes(), check=True)
