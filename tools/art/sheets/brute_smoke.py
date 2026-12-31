#!/usr/bin/env python3
"""December 31: the brute's chimneys always smoke. The first large view and the chest beating
pose had none; the smoke of the last back view is laid on their chimneys."""
import cv2, numpy as np
R = 'art/sheets/brute.jpg'; a = cv2.imread(R).astype(np.float32); k = 1.7
def take(x0, y0, x1, y1):
    c = a[int(y0 * k):int(y1 * k), int(x0 * k):int(x1 * k)].copy(); bg = np.median(c[:, :4].reshape(-1, 3), 0); al = np.clip((np.abs(c - bg).max(2) - 3) / 10, 0, 1); al = cv2.GaussianBlur(al, (0, 0), 1); return c, al
def lay(p, x, y, s=1.0):   # x, y: where the middle of the lower edge goes
    c, al = p; c = cv2.resize(c, None, fx=s, fy=s, interpolation=cv2.INTER_AREA); al = cv2.resize(al, None, fx=s, fy=s, interpolation=cv2.INTER_AREA)[..., None]; h, w = c.shape[:2]; X, Y = int(x * k), int(y * k) - h; b = a[Y:Y + h, X:X + w]; a[Y:Y + h, X:X + w] = b * (1 - al) + c * al
one, two = take(1336, 30, 1428, 83), take(1446, 30, 1536, 83)
lay(one, 145 - 19, 83); lay(two, 246 - 24, 83); lay(one, 282, 714, .46); lay(two, 334, 714, .46)
cv2.imwrite(R, a.clip(0, 255).astype(np.uint8), [1, 95])
