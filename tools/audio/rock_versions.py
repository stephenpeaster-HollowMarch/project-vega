#!/usr/bin/env python3
"""Level 3 (Stephen, December 31: "have distortions for using the unleash abilities and for the
boss fight. The intensity of the music should increase"). From music/rock.ogg, same length and
loop, so the game can change over on the beat:
rockhot.ogg  unleash: overdriven, an octave of growl below, the band opens and closes with the bar
rockboss.ogg boss: faster, harder drums, distorted guitars, a pounding low drum on every beat"""
import numpy as np, subprocess, sys
from scipy.signal import butter, sosfilt, sosfiltfilt, resample_poly
SR = 44100; H = 'music/'
def rd(p, extra=()): return np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', p, *extra, '-ac', '2', '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True, check=True).stdout, '<f4').reshape(-1, 2).astype(float)
def f(kind, c, y, n=2): return sosfiltfilt(butter(n, c, kind, fs=SR, output='sos'), y, axis=0)
def drive(y, g):   # four times the rate, so the distortion does not whistle
    u = resample_poly(y, 4, 1, axis=0); u = np.tanh(g * u + .18) - np.tanh(.18); return resample_poly(u, 1, 4, axis=0)[:len(y)]
def save(y, name, lufs=-14.5):
    y.astype('<f4').tofile('/tmp/rv.f32'); a = ['ffmpeg', '-hide_banner', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', '/tmp/rv.f32']; t = subprocess.run(a + ['-af', 'ebur128', '-f', 'null', '-'], capture_output=True, text=True).stderr; now = float(t[t.rindex('I:') + 2:].split()[0])
    subprocess.run(a + ['-v', 'error', '-af', f'volume={lufs - now}dB,alimiter=limit=0.89', '-c:a', 'libvorbis', '-q:a', '3', H + name], check=True); print(name, round(len(y) / SR, 3), 's, was', now, 'LUFS')
y = rd(H + 'rock.ogg'); bpm, first = 135.91, .110   # measured in steps of a hundredth, within 12 ms over the whole track
def band(y): return f('low', 170, y), y - f('low', 170, y)
low, top = band(y); peak = np.abs(y).max()
# unleash: everything through a hot amplifier, a growl one octave down, breathing with the beat
mid = f('band', [170, 5200], y); hot = drive(mid / peak, 7.0) * .42; growl = np.sign(f('low', 700, y)) * 0 + drive(f('band', [80, 500], y) / peak, 14) * .20; t = np.arange(len(y)) / SR; b = ((t - first) * bpm / 60) % 1; pump = (.62 + .38 * np.clip(b / .45, 0, 1))[:, None]
air = f('high', 5200, y) / peak * .7; h = low / peak * 1.15 + (hot + growl + air) * pump; save(np.tanh(1.25 * h), 'rockhot.ogg')
# boss: eight percent faster at the same pitch, guitars distorted, drums hit harder, a big drum on every beat
k = 1.08; q = rd(H + 'rock.ogg', ('-af', f'atempo={k}')); low, top = band(q); p = np.abs(q).max(); e = np.sqrt(f('low', 30, (top.mean(1) ** 2)).clip(1e-9)); slow = np.sqrt(f('low', 2.5, top.mean(1) ** 2).clip(1e-9)); hit = np.clip(e / slow, .6, 2.4)[:, None] ** .6
g = drive(f('band', [220, 4600], q) / p, 5.0) * .34; z = low / p * 1.2 + top / p * hit * .75 + g; drum = np.zeros(int(.34 * SR)); u = np.arange(len(drum)) / SR; drum = np.sin(2 * np.pi * (48 * u + 9 * (1 - np.exp(-u * 38)))) * np.exp(-u / .11) * np.minimum(1, u / .002) + .25 * np.random.default_rng(1).normal(size=len(u)) * np.exp(-u / .008)
step = 60 / (bpm * k); at = first / k; n = 0
while (at + n * step) * SR + len(drum) < len(z): i = int((at + n * step) * SR); z[i:i + len(drum)] += drum[:, None] * (.62 if n % 4 == 0 else .40); n += 1
save(np.tanh(1.2 * z), 'rockboss.ogg', -13.0)
