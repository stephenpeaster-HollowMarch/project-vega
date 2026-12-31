#!/usr/bin/env python3
"""Puts the poses that were redrawn alone back into their sheets, and mirrors Vega's small poses so her headset sits on her left ear. poses.py <folder with the new drawings> <parts.json>"""
import cv2, json, sys, numpy as np
D, M = sys.argv[1], json.load(open(sys.argv[2])); R = 'art/sheets/'
bg = lambda p: np.median(p.reshape(-1, 3), 0)
def lay(a, x0, y0, x1, y1, new, scale=1.0, foot=None):
    """Clear the old place, put the drawing in with its feet on the same line."""
    g = bg(a[:20]); a[y0:y1, x0:x1] = g
    d = np.abs(new.astype(float) - bg(new[:12])).max(2) > 22; ys, xs = np.where(d); new = new[ys.min():ys.max() + 1, xs.min():xs.max() + 1].astype(np.float32) * (g / bg(new[:12]))
    new = cv2.resize(new, None, fx=scale, fy=scale, interpolation=cv2.INTER_AREA); h, w = new.shape[:2]
    X = max(4, (x0 + x1) // 2 - w // 2); Y = min(a.shape[0] - h - 4, y1 - 4 - h); m = np.clip(new / g, 0, 1.08); a[Y:Y + h, X:X + w] = np.clip(a[Y:Y + h, X:X + w] * m, 0, 255); print(X, Y, w, h)
for n, flip in (('soldier-rally', 0), ('heavy-proud', 0), ('vega-carry', 1), ('vega-cheer', 1), ('nyx-pair', 0)):
    s, x0, y0, x1, y1, ox, oy, q = M[n]; a = cv2.imread(R + s + '.jpg').astype(np.float32); p = cv2.imread(D + '/' + n + '.jpg')
    if flip: p = p[:, ::-1]
    lay(a, x0, y0, x1, y1, p, q / 1024.0); cv2.imwrite(R + s + '.jpg', a.clip(0, 255).astype(np.uint8), [1, 95])
a = cv2.imread(R + 'vega.jpg')
for x, y, w, h in ((92, 1061, 163, 208), (292, 1059, 208, 208), (511, 1092, 160, 169)): a[y - 3:y + h + 3, x - 3:x + w + 3] = a[y - 3:y + h + 3, x - 3:x + w + 3][:, ::-1].copy()
cv2.imwrite(R + 'vega.jpg', a, [1, 95])
