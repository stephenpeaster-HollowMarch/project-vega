#!/usr/bin/env python3
"""December 31: the thresher has THREE pipes behind his head and their openings glow. Both back
views had a short fourth one and black openings."""
import cv2, numpy as np
R = 'art/sheets/thresher.jpg'; a = cv2.imread(R); Q = 3.75; Z = 8 / Q   # points below are measured 3.75 times enlarged
def view(x0, off, plate, back, line, mouths, swatch, pipe=None):
    c = cv2.resize(a[110:240, x0:x0 + 200], None, fx=8, fy=8, interpolation=cv2.INTER_CUBIC); P = lambda l: np.round((np.array(l, float) - [off, 0]) * Z).astype(np.int32)
    o = c.copy(); sx, sy = P([swatch])[0]; grey = np.median(c[sy - 8:sy + 8, sx - 8:sx + 8].reshape(-1, 3), 0)
    if back is not None: cv2.fillPoly(o, [P(back)], tuple(float(v) for v in np.median(c[:30, :60].reshape(-1, 3), 0)), cv2.LINE_AA)
    if pipe: 
        l, r, y0, y1 = pipe; L, T = P([(l, y0)])[0]; Rr, B = P([(r, y1)])[0]; src = c[T - 10:T - 2, L:Rr].mean(0); o[T:B, L:Rr] = src[None]
    m = np.zeros(o.shape[:2], np.uint8); cv2.fillPoly(m, [P(plate)], 255); h = np.linspace(1.16, .92, o.shape[0])[:, None, None]; al = cv2.GaussianBlur(m, (0, 0), 2)[..., None] / 255.; o = np.clip(o * (1 - al) + grey * h * al, 0, 255).astype(np.uint8)
    cv2.polylines(o, [P(line)], False, (26, 24, 26), int(5 * Z), cv2.LINE_AA)
    for x, y, rx, ry, tilt in mouths:
        X, Y = P([(x, y)])[0]
        for s, ink in ((1.0, (20, 34, 120)), (.88, (24, 84, 226)), (.68, (40, 140, 252)), (.42, (120, 214, 255))): cv2.ellipse(o, (int(X), int(Y + (1 - s) * ry * Z * .25)), (int(rx * s * Z), int(ry * s * Z)), tilt, 0, 360, ink, -1, cv2.LINE_AA)
    a[110:240, x0:x0 + 200] = cv2.resize(o, (200, 130), interpolation=cv2.INTER_AREA)
view(1660, 0, [(222, 345), (246, 300), (400, 296), (400, 428), (216, 428), (196, 410)], [(214, 246), (326, 246), (326, 300), (240, 300), (222, 322)], [(206, 362), (246, 299), (352, 296)], [(82, 160, 24, 33, 20), (308, 110, 29, 36, 20), (546, 133, 32, 34, 0)], (425, 370))
view(2260, 750, [(1052, 304), (1234, 304), (1234, 418), (1052, 418)], None, [(1040, 303), (1246, 303)], [(847, 125, 35, 40, 0), (1140, 105, 35, 38, 0), (1445, 127, 37, 41, 0)], (1255, 350), (1088, 1202, 246, 303))
cv2.imwrite(R, a, [1, 95])
# From the side: the black warning stripes of the shoulder, only on its yellow paint.
a = cv2.imread(R); x0, y0 = 1230, 130; c = cv2.resize(a[y0:y0 + 200, x0:x0 + 270], None, fx=5, fy=5, interpolation=cv2.INTER_CUBIC); h = cv2.cvtColor(c, cv2.COLOR_BGR2HSV)
paint = ((h[..., 0] > 12) & (h[..., 0] < 32) & (h[..., 1] > 110) & (h[..., 2] > 120)).astype(np.uint8); m = np.zeros(paint.shape, np.uint8)
for p in ([(496, 432), (556, 424), (556, 560), (520, 545), (472, 500)], [(640, 432), (702, 432), (702, 470), (640, 575)], [(806, 430), (872, 440), (832, 585), (776, 585), (776, 540)]): cv2.fillPoly(m, [np.array(p, np.int32)], 1)
w = cv2.GaussianBlur((cv2.morphologyEx(paint, cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8)) * m).astype(np.float32), (0, 0), 1.6)[..., None]; d = c.astype(np.float32); dark = d.mean(2, keepdims=True) * .16 + np.array([34, 40, 42.]); c = np.clip(d * (1 - w) + dark * w, 0, 255).astype(np.uint8)
a[y0:y0 + 200, x0:x0 + 270] = cv2.resize(c, (270, 200), interpolation=cv2.INTER_AREA); cv2.imwrite(R, a, [1, 95])
