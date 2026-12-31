#!/usr/bin/env python3
"""December 31: Nyx's small armed poses held the cannon across her waist, they are gone (her
hold gets a sheet of its own). The clips in her hair get the teal light of the close-up."""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
R = 'art/sheets/nyx.jpg'; Z = 8
a = Image.open(R).convert('RGB'); n = np.asarray(a).copy(); bg = np.median(n[1500:1526, 1000:1500].reshape(-1, 3), 0); box = n[1075:1530, :940]; box[:] = np.clip(bg + np.random.default_rng(1).normal(0, .6, box.shape), 0, 255); a = Image.fromarray(n)
# view: its corner on the sheet, then each clip as points along its middle, four times enlarged
CLIPS = [((250, 70), [[(178, 108), (105, 245)], [(470, 108), (530, 250)]], 40), ((770, 70), [[(218, 110), (165, 265)], [(508, 120), (562, 183)]], 40), ((1260, 70), [[(318, 112), (292, 200), (252, 258)]], 42), ((1770, 70), [[(205, 125), (140, 275)], [(450, 115), (500, 270)]], 40), ((2300, 70), [[(222, 115), (160, 265)], [(497, 115), (557, 265)]], 40)]
def along(pts, t):
    pts = np.array(pts, float); d = np.r_[0, np.cumsum(np.hypot(*np.diff(pts, axis=0).T))]; return np.array([np.interp(t * d[-1], d, pts[:, 0]), np.interp(t * d[-1], d, pts[:, 1])])
for (x, y), clips, wide in CLIPS:
    c = a.crop((x, y, x + 180, y + 80)).resize((180 * Z, 80 * Z), Image.LANCZOS); d = ImageDraw.Draw(c); k = Z / 4
    for pts in clips:
        w = wide * (.5 if pts[0][0] == 508 else 1)
        def bar(t0, t1, width, ink): p = [tuple(along(pts, t) * k) for t in np.linspace(t0, t1, 12)]; d.line(p, fill=ink, width=round(width * k), joint='curve'); [d.ellipse((q[0] - width * k / 2, q[1] - width * k / 2, q[0] + width * k / 2, q[1] + width * k / 2), fill=ink) for q in (p[0], p[-1])]
        bar(.10, .90, w * .84, (26, 26, 36)); bar(.10, .90, w * .60, (44, 44, 58)); bar(.30, .70, w * .40, (20, 120, 125)); bar(.31, .69, w * .28, (58, 226, 214)); bar(.36, .60, w * .10, (205, 255, 250))
    a.paste(c.resize((180, 80), Image.LANCZOS), (x, y))
a.save(R, quality=95)
