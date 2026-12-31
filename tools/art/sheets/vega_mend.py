#!/usr/bin/env python3
"""December 31: Vega's sheet against the approved original: fourth view with the braid down her
back, headset on the third head, no soft small poses, the boot of the detail box from the side
view. vega_mend.py <before> <back view 1536> <head 3>"""
import sys, cv2, numpy as np
from PIL import Image, ImageDraw
s = Image.open(sys.argv[1]).convert('RGB'); L = Image.LANCZOS
b = Image.open(sys.argv[2]).convert('RGB').resize((980, 980), L).crop((285, 0, 695, 980)); s.paste(b.crop((0, 0, 410, 480)), (1660, 60))
h = Image.open(sys.argv[3]).convert('RGB').resize((385, 385), L).crop((210, 60, 330, 300)); s.paste(h, (1540, 1150))
n = np.asarray(s).copy(); bg = np.median(n[1500:1526, 1200:1800].reshape(-1, 3), 0); box = n[1052:1530, :715]; box[:] = np.clip(bg + np.random.default_rng(2).normal(0, .6, box.shape), 0, 255)
# the boot, whole, from the side view
x0, y0, x1, y1 = 1262, 776, 1432, 1030; c = n[y0:y1, x0:x1].copy(); X0, Y0, X1, Y1 = 2474, 1297, 2664, 1486; hh = Y1 - Y0 - 8; c = np.asarray(Image.fromarray(c).resize((round((x1 - x0) * hh / (y1 - y0)), hh), L)); n[Y0:Y1, X0:X1] = bg; q = (X0 + X1 - c.shape[1]) // 2; n[Y0 + 4:Y0 + 4 + hh, q:q + c.shape[1]] = c
Image.fromarray(n).save('art/sheets/vega.jpg', quality=95)
