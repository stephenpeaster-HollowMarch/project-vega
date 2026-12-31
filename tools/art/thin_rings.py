#!/usr/bin/env python3
"""The target rings on large enemies, thinner and solid (Stephen, December 31, 154). Made from
the approved rings: the band is squeezed towards its middle line, the four pointers get slimmer.
The QTE keeps its own rings (assets/duel/marks.png), it is not touched."""
import numpy as np
from PIL import Image
from scipy.ndimage import map_coordinates
BAND, SLIM = .64, .72   # how much of the thickness stays, and of the width of the pointers
def thin(im, rc):
    a = np.asarray(im.convert('RGBA')).astype(float); a[..., :3] *= a[..., 3:] / 255; n = a.shape[0]; K = 2; g = (np.arange(n * K) + .5) / K - n / 2; x, y = np.meshgrid(g, g); r = np.hypot(x, y); t = np.arctan2(y, x)
    src = rc + (r - rc) / BAND; near = np.round(t / (np.pi / 2)) * np.pi / 2; d = t - near; edge = np.radians(17); w = np.abs(d) * 1.0
    d2 = np.where(w < edge * SLIM, d / SLIM, np.sign(d) * (edge + (w - edge * SLIM) * (np.pi / 4 - edge) / (np.pi / 4 - edge * SLIM))); u = near + d2
    c = [src * np.sin(u) + n / 2 - .5, src * np.cos(u) + n / 2 - .5]; o = np.stack([map_coordinates(a[..., k], c, order=1, cval=0) for k in range(4)], -1); o[src < 0] = 0
    o = o.reshape(n, K, n, K, 4).mean((1, 3)); al = np.clip(o[..., 3:] * 1.06, 0, 255); o[..., :3] = np.where(al > 0, o[..., :3] * 255 / np.maximum(o[..., 3:], 1), 0); o[..., 3:] = al; return Image.fromarray(o.clip(0, 255).astype(np.uint8))
def middle(im):   # the middle line of the band, measured between the pointers
    a = np.asarray(im.convert('RGBA'))[..., 3]; n = a.shape[0]; v = np.arange(n // 2 - 4); s = np.mean([a[(n / 2 + v * np.sin(q)).astype(int), (n / 2 + v * np.cos(q)).astype(int)] for q in np.radians((45, 135, 225, 315, 35, 55))], 0); on = np.where(s > 128)[0]; return (on[0] + on[-1]) / 2, on[-1] - on[0]
gold = Image.open('assets/duel/marks.png').crop((0, 0, 512, 512)); blue = Image.open('assets/duel/locked.png')
for im, name in ((gold, 'target_tap'), (blue, 'target_locked')):
    rc, wide = middle(im); out = thin(im, rc); out.save('assets/duel/%s.png' % name, optimize=True); print(name, 'middle %.0f, band %d ->' % (rc, wide), middle(out)[1])
