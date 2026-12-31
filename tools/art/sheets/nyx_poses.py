#!/usr/bin/env python3
"""December 31: Nyx's small armed poses held the cannon across her waist. In their place
stands the picture of her that is approved and runs in the game, cannon at her right hip."""
import json, numpy as np
from PIL import Image
H = 'tools/bridge3d/'; R = 'art/sheets/nyx.jpg'
a = Image.open(R).convert('RGB'); n = np.asarray(a).copy(); bg = np.median(n[1500:1526, 1000:1500].reshape(-1, 3), 0); box = n[1075:1530, :940]; box[:] = np.clip(bg + np.random.default_rng(1).normal(0, .6, box.shape), 0, 255); a = Image.fromarray(n)
d = json.load(open(H + 'nyx_film.json')); x = 330
for page, clip, i in (('play', 'idle', 0),):
    f = d[page]['clips'][clip][i]; c = Image.open(H + f'nyx_{page}.png').convert('RGBA').crop((f[0], f[1], f[0] + f[2], f[1] + f[3])); s = 400 / c.height; p = np.asarray(c).astype(float); al = p[..., 3:] / 255
    # Half transparent edge pixels keep a rim of the old background: they take the colour next to them.
    from scipy import ndimage as nd
    solid = nd.binary_erosion(p[..., 3] > 235, iterations=2); idx = nd.distance_transform_edt(~solid, return_distances=False, return_indices=True); near = nd.distance_transform_edt(~solid) < 4; p[..., :3][near] = p[..., :3][tuple(idx)][near]
    # The film's cut is stepped: a soft, slightly tighter edge.
    p[..., 3] = np.clip((nd.gaussian_filter(p[..., 3], 2.2) / 255 - .5) / .4, 0, 1) * 255
    c = Image.fromarray(p.astype('uint8'), 'RGBA').resize((round(c.width * s), 400), Image.LANCZOS); a.paste(c, (x, 1100), c); print(clip, x, c.width); x += c.width + 170
a.save(R, quality=95)
