"""Lays the four painted views back on to a part. parts_uv.py <part.glb> <views.json> <painting> <out.glb> <out.jpg>
Every triangle takes the view that looks at it most directly and really sees it. The painting itself is the surface, nothing is redrawn."""
import json, struct, sys, os
import numpy as np, cv2
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import parts
def glb(path):
    d = open(path, 'rb').read(); l = struct.unpack('<I', d[12:16])[0]; return json.loads(d[20:20 + l]), d[28 + l:]
src, book, paint, out, pic = sys.argv[1:6]; book = json.load(open(book)); j, b = glb(src); n = j['accessors'][0]['count']; P = np.frombuffer(b, '<f4', n * 3).reshape(-1, 3).astype(float); C = np.frombuffer(b, '<f4', n * 4, n * 24).reshape(-1, 4); T = P.reshape(-1, 3, 3)
N = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-9; mid, wide = np.array(book['middle']), book['wide']; S = 1024; best = np.full(len(T), -9.0); uv = np.zeros((len(T), 3, 2))
for k, (X, Y, B) in enumerate(book['views']):
    X, Y, B = map(np.array, (X, Y, B)); q = np.stack([((T - mid) @ X / wide + .5) * S, (.5 - (T - mid) @ Y / wide) * S], 2); deep = ((T - mid) @ B).mean(1); ids = np.full((S, S), -1, np.int32)
    for t in np.argsort(deep): cv2.fillConvexPoly(ids, np.round(q[t] * 16).astype(np.int32), int(t), cv2.LINE_8, 4)
    near = np.full((S, S), -9.0); near[ids >= 0] = deep[ids[ids >= 0]]; c = np.clip(np.round(q.mean(1)).astype(int), 0, S - 1); seen = near[c[:, 1], c[:, 0]] - deep < .06; face = N @ B; worth = face + np.where(seen, 0, -1.2) + np.where(face > .05, 0, -2); m = worth > best; best[m] = worth[m]
    uv[m] = (q[m] + np.array([k % 2, k // 2]) * S) / (2 * S)
s = parts.Shape(); s.p = [tuple(v) for v in P]; s.c = [tuple(v[:3]) for v in C]; parts.save(s, out)
d = bytearray(open(out, 'rb').read()); l = struct.unpack('<I', d[12:16])[0]; at = 28 + l + n * 40; d[at:at + n * 8] = uv.reshape(-1, 2).astype('<f4').tobytes(); open(out, 'wb').write(d)
im = cv2.imread(paint); im = cv2.resize(im, (2 * S, 2 * S), interpolation=cv2.INTER_AREA) if im.shape[0] != 2 * S else im
# white paper around the outline must never shine through: every outline is carried outward
paper = (im.min(2) > 236).astype(np.uint8); paper = cv2.dilate(paper, np.ones((3, 3))); _, lab = cv2.distanceTransformWithLabels(paper, cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL); y, x = np.nonzero(paper == 0); where = np.zeros((lab.max() + 1, 2), int); where[lab[y, x]] = np.stack([y, x], 1); hy, hx = np.nonzero(paper); w = where[lab[hy, hx]]; im[hy, hx] = im[w[:, 0], w[:, 1]]
cv2.imwrite(pic, cv2.resize(im, (1024, 1024), interpolation=cv2.INTER_AREA), [cv2.IMWRITE_JPEG_QUALITY, 92]); print('seen', round(float((best > 0).mean() * 100)), 'percent of the triangles')
