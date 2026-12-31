#!/usr/bin/env python3
"""Lays the ONE approved painting of the shield onto a picture. A flat plate seen from anywhere is an exact perspective
warp, so its shape and bands can never change again. Needs numpy and Pillow.
  python3 lay_shield.py <shield on flat green> <picture without shield> <out.png> x,y x,y x,y x,y [mask of what stands in front]
The four points: where its top left, top right, bottom right, bottom left corner (of its bounding box) land,
from shield-frames.json, scaled to the picture. The mask: white = lies in front of the shield (the sword, for example)."""
import sys, numpy as np
from PIL import Image, ImageFilter
def cut(f):
    a = np.asarray(Image.open(f).convert('RGB')).astype(float); r, g, b = a[..., 0], a[..., 1], a[..., 2]
    out = (g - np.maximum(r, b)) > 60; ys, xs = np.where(~out); a = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]; out = out[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    light = a.min(2); glass = np.clip((205 - light) / 60, 0, 1)            # pale rim and white bands stay solid, blue glass lets through
    al = np.where(out, 0, 255 * (1 - .55 * glass)); dark = a.sum(2) < 330; al[dark & ~out] = 255
    im = Image.fromarray(np.dstack([a, al]).astype(np.uint8), 'RGBA'); im.putalpha(im.getchannel('A').filter(ImageFilter.MinFilter(3))); return im
def warp(im, q, size):
    w, h = im.size; A = []; B = []
    for (X, Y), (x, y) in zip(q, ((0, 0), (w, 0), (w, h), (0, h))): A += [[X, Y, 1, 0, 0, 0, -x * X, -x * Y], [0, 0, 0, X, Y, 1, -y * X, -y * Y]]; B += [x, y]
    return im.transform(size, Image.PERSPECTIVE, np.linalg.solve(np.array(A, float), np.array(B, float)), Image.BICUBIC)
if __name__ == '__main__':
    s, p, o = sys.argv[1:4]; q = [tuple(map(float, c.split(','))) for c in sys.argv[4:8]]; pic = Image.open(p).convert('RGBA')
    layer = warp(cut(s), q, pic.size)
    if len(sys.argv) > 8: m = np.asarray(Image.open(sys.argv[8]).convert('L').resize(pic.size)) > 127; l = np.array(layer); l[m, 3] = 0; layer = Image.fromarray(l)
    Image.alpha_composite(pic, layer).convert('RGB').save(o)
