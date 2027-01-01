"""Lays the painted views back on to the body of boss 1. bake.py <folder with views.json and *-3d> <folder with paintings> <size> <out.png> [name...]
Every point of the surface takes its colour from the painting that looks at it most directly and really sees it."""
import json, struct, sys, io, os
import numpy as np, cv2
from PIL import Image
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
def glb(path):
    d = open(path, 'rb').read(); l = struct.unpack('<I', d[12:16])[0]; return json.loads(d[20:20 + l]), d[28 + l:]
def read(j, b, i):
    a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; t = {5126: '<f4', 5125: '<u4', 5123: '<u2', 5121: 'u1'}[a['componentType']]; n = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]
    o = v.get('byteOffset', 0) + a.get('byteOffset', 0); s = v.get('byteStride', 0); w = np.dtype(t).itemsize * n
    if s and s != w: return np.stack([np.frombuffer(b, t, n, o + k * s) for k in range(a['count'])])
    return np.frombuffer(b, t, n * a['count'], o).reshape(-1, n)
def raster(tri, size, order=None):
    """Which triangle covers each pixel, and where in it. tri: T x 3 x 2 in pixels."""
    ids = np.full((size, size), -1, np.int32); S = 16
    for t in (order if order is not None else range(len(tri))): cv2.fillConvexPoly(ids, np.round(tri[t] * S).astype(np.int32), int(t), cv2.LINE_8, 4)
    y, x = np.nonzero(ids >= 0); t = ids[y, x]; a, b, c = tri[t, 0], tri[t, 1], tri[t, 2]; p = np.stack([x, y], 1)
    d = (b[:, 1] - c[:, 1]) * (a[:, 0] - c[:, 0]) + (c[:, 0] - b[:, 0]) * (a[:, 1] - c[:, 1]); d[np.abs(d) < 1e-9] = 1e-9
    u = ((b[:, 1] - c[:, 1]) * (p[:, 0] - c[:, 0]) + (c[:, 0] - b[:, 0]) * (p[:, 1] - c[:, 1])) / d; v = ((c[:, 1] - a[:, 1]) * (p[:, 0] - c[:, 0]) + (a[:, 0] - c[:, 0]) * (p[:, 1] - c[:, 1])) / d
    w = np.clip(np.stack([u, v, 1 - u - v], 1), 0, 1); return ids, y, x, t, w / w.sum(1, keepdims=True)
def fit(paint, photo):
    """The painter moved some edges by a few pixels. First the whole picture, then part by part, on to the photograph."""
    n = 1024; g = lambda im: cv2.GaussianBlur(cv2.cvtColor(cv2.resize(im, (n, n)), cv2.COLOR_BGR2GRAY), (0, 0), 2.0)
    mask = lambda im: (np.abs(cv2.resize(im, (n, n)).astype(int) - im[4, 4]).sum(2) > 46).astype(np.uint8) * 255
    c = cv2.createCLAHE(3.0, (8, 8)); sift = cv2.SIFT_create(6000); ka, da = sift.detectAndCompute(c.apply(g(photo)), None); kb, db = sift.detectAndCompute(c.apply(g(paint)), None)
    pairs = [m for m, o in cv2.BFMatcher().knnMatch(da, db, k=2) if m.distance < .8 * o.distance]; A, B = np.float32([ka[m.queryIdx].pt for m in pairs]), np.float32([kb[m.trainIdx].pt for m in pairs])
    near = np.linalg.norm(A - B, axis=1) < 60; M, ok = cv2.estimateAffine2D(A[near], B[near], method=cv2.RANSAC, ransacReprojThreshold=5.0) if near.sum() > 12 else (None, None) # the painted details themselves, not the outline: a stump or a wire must not pull at the rest
    print('   ', int(near.sum()), 'common points,', int(ok.sum()) if ok is not None else 0, 'agree')
    if M is None or ok.sum() < 12: M = np.eye(2, 3); _, M = cv2.findTransformECC(cv2.GaussianBlur(mask(photo), (0, 0), 6), cv2.GaussianBlur(mask(paint), (0, 0), 6), M.astype(np.float32), cv2.MOTION_AFFINE, (3, 200, 1e-6), None, 5)
    near = cv2.warpAffine(cv2.resize(paint, (n, n)), M, (n, n), flags=cv2.INTER_LINEAR | cv2.WARP_INVERSE_MAP, borderMode=cv2.BORDER_REPLICATE)
    flow = cv2.DISOpticalFlow_create(2); flow.setFinestScale(2); f = flow.calc(c.apply(g(photo)), c.apply(g(near)), None)
    f = cv2.GaussianBlur(f, (0, 0), 9); f = np.clip(f, -14, 14); print('   moved', np.round(M[:, 2], 1), 'scaled', np.round([M[0, 0], M[1, 1]], 3), 'parts by up to', round(float(np.abs(f).max()), 1), 'of 1024')
    y, x = np.mgrid[0:n, 0:n].astype(np.float32); x2, y2 = x + f[..., 0], y + f[..., 1]; mx = M[0, 0] * x2 + M[0, 1] * y2 + M[0, 2]; my = M[1, 0] * x2 + M[1, 1] * y2 + M[1, 2]; k = paint.shape[0] / n
    N = paint.shape[0]; return cv2.remap(paint, cv2.resize(mx, (N, N)) * k, cv2.resize(my, (N, N)) * k, cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE)
def look_up(img, q):
    """Colours at a long list of places (remap takes no row longer than 32767)."""
    n = -len(q) % 4096; a = np.concatenate([q, np.repeat(q[-1:], n, 0)]).astype(np.float32).reshape(-1, 4096, 2); r = np.concatenate([cv2.remap(img, k[..., 0], k[..., 1], cv2.INTER_LINEAR) for k in np.array_split(a, max(1, len(a) // 8192 + 1))]); return r.reshape(len(q) + n, -1)[:len(q)]
def main():
    photos, paints, size, out = sys.argv[1], sys.argv[2], int(sys.argv[3]), sys.argv[4]; book = json.load(open(photos + '/views.json')); names = sys.argv[5:] or list(book['views'])
    j, b = glb(ROOT + '/tools/bridge3d/dreadnought.glb'); p = j['meshes'][0]['primitives'][0]; P = read(j, b, p['attributes']['POSITION']).astype(float); UV = read(j, b, p['attributes']['TEXCOORD_0']).astype(float); F = read(j, b, p['indices']).reshape(-1, 3).astype(int)
    N = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]); N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-12
    VN = np.zeros_like(P); [np.add.at(VN, F[:, k], N) for k in range(3)]; VN /= np.linalg.norm(VN, axis=1, keepdims=True) + 1e-12
    ids, y, x, t, w = raster(UV[F] * size - .5, size); at = (P[F[t]] * w[..., None]).sum(1); nn = (VN[F[t]] * w[..., None]).sum(1); nn /= np.linalg.norm(nn, axis=1, keepdims=True) + 1e-12
    j2, b2 = glb(ROOT + '/tools/bridge3d/dreadnought_parts.glb'); v = j2['bufferViews'][j2['images'][0]['bufferView']]; o = v.get('byteOffset', 0); old = cv2.cvtColor(np.asarray(Image.open(io.BytesIO(b2[o:o + v['byteLength']])).convert('RGB')), cv2.COLOR_RGB2BGR); old = cv2.resize(old, (size, size), interpolation=cv2.INTER_CUBIC)
    total, weight = np.zeros((len(y), 3)), np.zeros(len(y)); mid, wide = np.array(book['middle']), book['wide']; Z = 2048
    for name in names:
        file = next((f for f in ('%s/%s.jpg' % (paints, name), '%s/%s.png' % (paints, name)) if os.path.exists(f)), None)
        if not file: continue
        X, Y, back = [np.array(a) for a in book['views'][name]]; photo = cv2.imread('%s/%s.png' % (photos, name)); paint = cv2.imread(file); paint = cv2.resize(paint, (Z, Z), interpolation=cv2.INTER_CUBIC) if paint.shape[0] != Z else paint; print(name); good = fit(paint, photo)
        sx = lambda q: np.stack([((q - mid) @ X / wide + .5) * Z - .5, (.5 - (q - mid) @ Y / wide) * Z - .5], 1); deep = lambda q: (q - mid) @ back
        pv, dv = sx(P), deep(P); vis, vy, vx, vt, vw = raster(pv[F], Z, np.argsort(dv[F].mean(1))); zb = np.full((Z, Z), -9.0, np.float32); zb[vy, vx] = (dv[F[vt]] * vw).sum(1); zb = cv2.dilate(zb, np.ones((3, 3)))
        q, d = sx(at), deep(at); face = nn @ back; seen = zb[np.clip(np.round(q[:, 1]).astype(int), 0, Z - 1), np.clip(np.round(q[:, 0]).astype(int), 0, Z - 1)] - d < .012
        mask = (np.abs(good.astype(int) - paint[6, 6]).sum(2) > 40).astype(np.uint8); mask = cv2.erode(mask, np.ones((5, 5))).astype(np.float32); inside = look_up(mask, q)[:, 0]
        col = look_up(good, q)
        k = np.where(seen & (face > .12), np.clip(face, 0, 1) ** 7, 0) * inside; total += col * k[:, None]; weight += k; print('   sees', round(float((k > 1e-4).mean() * 100)), 'percent of him')
    img = old.copy(); sure = np.clip(weight / .004, 0, 1)[:, None]; img[y, x] = np.clip(total / np.maximum(weight, 1e-9)[:, None] * sure + old[y, x] * (1 - sure), 0, 255)
    hole = (ids < 0).astype(np.uint8); dist, lab = cv2.distanceTransformWithLabels(hole, cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL); where = np.zeros((lab.max() + 1, 2), int); where[lab[y, x]] = np.stack([y, x], 1); hy, hx = np.nonzero((hole > 0) & (dist < 12)); s = where[lab[hy, hx]]; img[hy, hx] = img[s[:, 0], s[:, 1]]
    cv2.imwrite(out, img, [cv2.IMWRITE_JPEG_QUALITY, 92]); print('painted', round(float((weight > .004).mean() * 100)), 'percent')
main()
