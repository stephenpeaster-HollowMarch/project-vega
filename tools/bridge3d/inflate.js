 // Unpacks a gzip file where the browser cannot do it itself (before 2023). It takes the
 // place of a second, unpacked engine of 40 MB on the page.
 const unpack = (z, size) => {
  let p = 10; const flag = z[3];
  if (flag & 4) p += 2 + z[p] + (z[p + 1] << 8);
  if (flag & 8) while (z[p++]);
  if (flag & 16) while (z[p++]);
  if (flag & 2) p += 2;
  if (!size) size = z[z.length - 4] + z[z.length - 3] * 256 + z[z.length - 2] * 65536 + z[z.length - 1] * 16777216;
  const out = new Uint8Array(size); let at = 0, hold = 0, have = 0;
  const bits = (n) => { while (have < n) { hold |= z[p++] << have; have += 8; } const v = hold & ((1 << n) - 1); hold >>>= n; have -= n; return v; };
  const tree = (lengths) => {
   const count = new Uint16Array(16), start = new Uint16Array(16), order = new Uint16Array(lengths.length);
   for (const l of lengths) count[l]++;
   count[0] = 0;
   for (let i = 1; i < 16; i++) start[i] = start[i - 1] + count[i - 1];
   lengths.forEach((l, i) => { if (l) order[start[l]++] = i; });
   return [count, order];
  };
  const read = ([count, order]) => { let code = 0, first = 0, index = 0; for (let l = 1; l < 16; l++) { code |= bits(1); const c = count[l]; if (code - c < first) return order[index + code - first]; index += c; first = (first + c) << 1; code <<= 1; } throw new Error('broken file'); };
  const LEN = [3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 67, 83, 99, 115, 131, 163, 195, 227, 258], LEX = [0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0];
  const FAR = [1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193, 257, 385, 513, 769, 1025, 1537, 2049, 3073, 4097, 6145, 8193, 12289, 16385, 24577], FEX = [0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12, 13, 13];
  for (let last = 0; !last;) {
   last = bits(1); const kind = bits(2);
   if (kind === 0) { hold = have = 0; const n = z[p] + (z[p + 1] << 8); p += 4; out.set(z.subarray(p, p + n), at); p += n; at += n; continue; }
   let words, far;
   if (kind === 1) { words = tree([...Array(288)].map((_, i) => i < 144 ? 8 : i < 256 ? 9 : i < 280 ? 7 : 8)); far = tree(Array(30).fill(5)); }
   else {
    const a = bits(5) + 257, b = bits(5) + 1, c = bits(4) + 4, small = Array(19).fill(0), all = [];
    for (let i = 0; i < c; i++) small[[16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15][i]] = bits(3);
    const t = tree(small);
    while (all.length < a + b) { const s = read(t); if (s < 16) all.push(s); else { const v = s === 16 ? all[all.length - 1] : 0, n = s === 16 ? 3 + bits(2) : s === 17 ? 3 + bits(3) : 11 + bits(7); for (let i = 0; i < n; i++) all.push(v); } }
    words = tree(all.slice(0, a)); far = tree(all.slice(a));
   }
   for (;;) {
    const s = read(words);
    if (s < 256) out[at++] = s;
    else if (s === 256) break;
    else { const n = LEN[s - 257] + bits(LEX[s - 257]), f = read(far), d = FAR[f] + bits(FEX[f]); for (let i = 0; i < n; i++, at++) out[at] = out[at - d]; }
   }
  }
  return out;
 };
